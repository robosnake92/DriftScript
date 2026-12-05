class_name SolverPlanner extends RefCounted

enum Mode { EXACT, FIRST_ORDER }


# Trajectories of every sample of one stroke, from `n0` to the target tick, in one flat array.
class StrokeTrajectories extends RefCounted:
	var traj := PackedVector2Array()
	var sample_count: int
	var length: int
	var n0: int
	var last_tick: int
	var reversed := false

	# Position at fractional sample index `f` and tick `n`, in the stroke's chosen direction.
	func at(f: float, n: int) -> Vector2:
		var k := mini(n, last_tick) - n0
		var g := (sample_count - 1) - f if reversed else f
		var i := int(g)
		if i >= sample_count - 1:
			return traj[(sample_count - 1) * length + k]
		return traj[i * length + k].lerp(traj[(i + 1) * length + k], g - i)

	func raw(sample: int, n: int) -> Vector2:
		return traj[sample * length + mini(n, last_tick) - n0]


const DELAY_FRACTIONS: Array[float] = [0.9, 0.7, 0.5]
# The plane overshoots tight turns by up to about this many px, so a plan this close to the
# airspace edge counts as leaving it when deciding whether to start later.
const EDGE_MARGIN := 20.0


# Writes as early as possible. If that drifts the plan to the airspace edge and time is
# spare before the reveal, the start is held back so less pre-distortion is needed.
static func plan(level: LevelDef, balance: Balance, mode: Mode) -> Plan:
	var out := _plan(level, balance, mode, 0)
	var inner := balance.airspace.grow(-EDGE_MARGIN)
	if _inside(out, inner):
		return out
	var hz := balance.sim_hz
	var spare := roundi(level.reveal * hz) - roundi(balance.solver_end_margin * hz) - out.last_smoke_tick
	for fraction in DELAY_FRACTIONS:
		if spare <= 0:
			break
		var delayed := _plan(level, balance, mode, int(spare * fraction))
		if _inside(delayed, inner) and not delayed.late:
			return delayed
	return out


static func _inside(p: Plan, area: Rect2) -> bool:
	for pos in p.cursor:
		if not area.has_point(pos):
			return false
	return true


static func _plan(level: LevelDef, balance: Balance, mode: Mode, delay: int) -> Plan:
	var wind := WindField.new(level.wind, balance)
	var layout := WordLayout.new(level, balance)
	var hz := balance.sim_hz
	var dt := 1.0 / hz
	var first_tick := roundi(level.reveal * hz)
	var target_tick := roundi((level.reveal + level.window * 0.5) * hz)
	var offsets := Legibility.slot_offsets(layout, wind, level.reveal, target_tick * dt, balance)
	var out := Plan.new(target_tick + 1, level.start, balance.airspace)
	var step_px := balance.plane_speed * dt
	var approach := balance.solver_approach

	var cur := level.start
	var tick := delay
	for slot in layout.slots:
		for poly in layout.strokes_world(slot, offsets[slot.index]):
			var samples := Glyphs.resample(poly, balance.solver_sample_spacing)
			var st := _trajectories(wind, samples, tick, target_tick, mode, dt)
			var count := samples.size()
			if st.raw(count - 1, tick).distance_to(cur) < st.raw(0, tick).distance_to(cur):
				st.reversed = true

			var n := tick
			var start_pt := Vector2.ZERO
			while true:
				n += 1
				start_pt = st.at(0.0, n)
				if step_px * (n - tick) >= cur.distance_to(start_pt) + 2.0 * approach \
						or n >= target_tick:
					break
			var heading := st.at(1.0, n) - start_pt
			var away := heading.normalized() if heading.length() > 0.0 else Vector2.RIGHT
			var app := start_pt - away * approach
			var split := tick + int((n - tick) * 0.8)
			for m in range(tick + 1, split + 1):
				out.put(m, cur.lerp(app, float(m - tick) / maxi(1, split - tick)), false)
			for m in range(split + 1, n + 1):
				out.put(m, app.lerp(start_pt, float(m - split) / maxi(1, n - split)), false)
			tick = n
			cur = start_pt

			var idx := 0.0
			while idx < count - 1 and tick < target_tick:
				var hi := minf(idx + 4.0, count - 1.0)
				if st.at(hi, tick + 1).distance_to(cur) <= step_px:
					idx = hi
				else:
					var lo := idx
					for _i in 20:
						var mid := (lo + hi) * 0.5
						if st.at(mid, tick + 1).distance_to(cur) < step_px:
							lo = mid
						else:
							hi = mid
					idx = hi
				tick += 1
				cur = st.at(idx, tick)
				out.put(tick, cur, true)
	out.finish(tick)
	out.late = out.last_smoke_tick > first_tick - roundi(balance.solver_end_margin * hz)
	return out


static func _trajectories(wind: WindField, samples: PackedVector2Array, n0: int, last_tick: int,
		mode: Mode, dt: float) -> StrokeTrajectories:
	var st := StrokeTrajectories.new()
	st.sample_count = samples.size()
	st.n0 = mini(n0, last_tick)
	st.last_tick = last_tick
	st.length = last_tick - st.n0 + 1
	var length := st.length
	st.traj.resize(st.sample_count * length)
	var top := length - 1
	if mode == Mode.EXACT:
		var pos := samples.duplicate()
		for s in st.sample_count:
			st.traj[s * length + top] = pos[s]
		var half := dt * 0.5
		for n in range(last_tick, st.n0, -1):
			var g0 := wind.gust_at(n * dt)
			var g1 := wind.gust_at(n * dt - half)
			var k := n - 1 - st.n0
			for s in st.sample_count:
				var p := pos[s]
				var k1 := wind.spatial(p, g0)
				p -= wind.spatial(p - k1 * half, g1) * dt
				pos[s] = p
				st.traj[s * length + k] = p
	else:
		var drift := PackedVector2Array()
		drift.resize(st.sample_count)
		for s in st.sample_count:
			st.traj[s * length + top] = samples[s]
		for n in range(last_tick - 1, st.n0 - 1, -1):
			var g := wind.gust_at(n * dt)
			var k := n - st.n0
			for s in st.sample_count:
				drift[s] += wind.spatial(samples[s], g) * dt
				st.traj[s * length + k] = samples[s] - drift[s]
	return st

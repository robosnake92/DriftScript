class_name Legibility extends RefCounted

class LetterReport extends RefCounted:
	var ch: String
	var slot_box: Rect2
	var samples := PackedVector2Array()
	var covered := PackedByteArray()
	var region_particles := PackedInt32Array()
	var on_letter := PackedByteArray()
	var coverage: float = 0.0
	var precision: float = 0.0
	var score: float = 0.0


class MomentReport extends RefCounted:
	var t: float
	var slot_offset: Array[Vector2] = []
	var letters: Array[LetterReport] = []
	# Particles in no slot region.
	var outside := PackedInt32Array()
	var score: float = 0.0


class LegibilityResult extends RefCounted:
	var moments: Array[MomentReport] = []
	var legibility: float = 0.0
	var stars: int = 0

	func worst_moment() -> int:
		var worst := 0
		for i in moments.size():
			if moments[i].score < moments[worst].score:
				worst = i
		return worst


# Pure: scores one particle snapshot at time `t`. `offsets` holds one translation per slot
# (all zero for a single reveal).
static func score_moment(layout: WordLayout, positions: PackedVector2Array,
		emit_times: PackedFloat32Array, t: float, offsets: Array[Vector2],
		balance: Balance) -> MomentReport:
	var report := MomentReport.new()
	report.t = t
	report.slot_offset = offsets
	var slots := layout.slots
	var region_count := slots.size()
	var regions: Array[Rect2] = []
	var centres := PackedVector2Array()
	for s in region_count:
		var box := Rect2(slots[s].box.position + offsets[s], slots[s].box.size)
		regions.append(box.grow_individual(
			balance.slot_margin_x, balance.slot_margin_y,
			balance.slot_margin_x, balance.slot_margin_y))
		centres.append(box.get_center())

	var members: Array[PackedInt32Array] = []
	members.resize(region_count)
	for i in positions.size():
		var p := positions[i]
		var owner := -1
		var nearest := INF
		for s in region_count:
			var r := regions[s]
			if p.x < r.position.x or p.x > r.end.x or p.y < r.position.y or p.y > r.end.y:
				continue
			var d := p.distance_squared_to(centres[s])
			if d < nearest:
				nearest = d
				owner = s
		if owner < 0:
			report.outside.append(i)
		else:
			members[owner].append(i)

	var total := 0.0
	for s in region_count:
		var letter := _score_letter(slots[s], offsets[s], members[s], positions, emit_times,
			t, balance)
		report.letters.append(letter)
		total += letter.score
	report.score = total / region_count if region_count > 0 else 0.0
	return report


static func summarise(moments: Array[MomentReport], thresholds: PackedFloat32Array) -> LegibilityResult:
	var result := LegibilityResult.new()
	result.moments = moments
	var sum := 0.0
	for m in moments:
		sum += m.score
	result.legibility = clampf(sum / moments.size(), 0.0, 1.0) if not moments.is_empty() else 0.0
	result.stars = stars_for(result.legibility, thresholds)
	return result


static func stars_for(legibility: float, thresholds: PackedFloat32Array) -> int:
	var stars := 0
	for threshold in thresholds:
		# Thresholds are stored as float32, so a score exactly on a threshold needs slack.
		if legibility >= threshold - 1e-6:
			stars += 1
	return stars


# Translation of every slot centre advected from `t_from` to `t_to` with the smoke integrator.
static func slot_offsets(layout: WordLayout, wind: WindField, t_from: float, t_to: float,
		balance: Balance) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var dt := 1.0 / balance.sim_hz
	var n0 := roundi(t_from * balance.sim_hz)
	var n1 := roundi(t_to * balance.sim_hz)
	for slot in layout.slots:
		var p := slot.centre
		for n in range(n0, n1):
			p = wind.advect_point(p, n * dt, dt)
		out.append(p - slot.centre)
	return out


static func zero_offsets(layout: WordLayout) -> Array[Vector2]:
	var out: Array[Vector2] = []
	out.resize(layout.slots.size())
	out.fill(Vector2.ZERO)
	return out


static func _score_letter(slot: WordLayout.Slot, offset: Vector2, members: PackedInt32Array,
		positions: PackedVector2Array, emit_times: PackedFloat32Array, t: float,
		balance: Balance) -> LetterReport:
	var letter := LetterReport.new()
	letter.ch = slot.ch
	letter.slot_box = Rect2(slot.box.position + offset, slot.box.size)
	letter.region_particles = members
	var origin := letter.slot_box.position

	var on_count := 0
	letter.on_letter.resize(members.size())
	var reach := PackedFloat32Array()
	reach.resize(members.size())
	var tol_sq := balance.stroke_tol * balance.stroke_tol
	for k in members.size():
		var idx := members[k]
		var local := positions[idx] - origin
		var best := INF
		for j in range(0, slot.segments.size(), 2):
			var c := Geometry2D.get_closest_point_to_segment(
				local, slot.segments[j], slot.segments[j + 1])
			best = minf(best, local.distance_squared_to(c))
		if best <= tol_sq:
			letter.on_letter[k] = 1
			on_count += 1
		var r := balance.smoke_r0 + balance.smoke_growth * (t - emit_times[idx]) + balance.cover_slack
		reach[k] = r * r
	letter.precision = float(on_count) / members.size() if not members.is_empty() else 0.0

	var sample_count := slot.samples.size()
	letter.samples.resize(sample_count)
	letter.covered.resize(sample_count)
	var covered_count := 0
	for i in sample_count:
		var q := slot.samples[i] + origin
		letter.samples[i] = q
		for k in members.size():
			if q.distance_squared_to(positions[members[k]]) <= reach[k]:
				letter.covered[i] = 1
				covered_count += 1
				break
	letter.coverage = float(covered_count) / sample_count if sample_count > 0 else 0.0
	letter.score = letter.coverage * letter.precision
	return letter

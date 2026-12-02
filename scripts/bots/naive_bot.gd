class_name NaiveBot extends RefCounted

const LEAD_PX := 18.0


# Writes every glyph undistorted at the reading-frame position, ignoring the wind.
static func plan(level: LevelDef, balance: Balance) -> Plan:
	var layout := WordLayout.new(level, balance)
	var dt := 1.0 / balance.sim_hz
	var step_px := balance.plane_speed * dt
	var horizon := roundi((level.reveal + level.window) * balance.sim_hz)
	var out := Plan.new(horizon + 1, level.start, balance.airspace)
	var cur := level.start
	var tick := 0
	for slot in layout.slots:
		for poly in layout.strokes_world(slot):
			var pts := Glyphs.resample(poly, step_px)
			if pts[pts.size() - 1].distance_to(cur) < pts[0].distance_to(cur):
				pts.reverse()
			var n := tick + maxi(1, int((cur.distance_to(pts[0]) + LEAD_PX) / step_px))
			for m in range(tick + 1, n + 1):
				out.put(m, cur.lerp(pts[0], float(m - tick) / (n - tick)), false)
			tick = n
			for i in range(1, pts.size()):
				tick += 1
				out.put(tick, pts[i], true)
			cur = pts[pts.size() - 1]
	out.finish(mini(tick, horizon))
	out.late = out.last_smoke_tick > roundi(level.reveal * balance.sim_hz)
	return out

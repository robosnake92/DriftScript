class_name GustSchedule extends RefCounted

const MAX_TRIES := 100


# Draws `count` gusts from the seeded ranges, rejecting any whose start is closer than
# `min_gap` to an earlier gust. Returns an empty array and fills `errors` on failure.
static func generate(spec: Dictionary, errors: PackedStringArray) -> Array[LevelDef.GustDef]:
	var out: Array[LevelDef.GustDef] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec.get("seed", 0))
	var count := int(spec.get("count", 0))
	var t_min := float(spec.get("t_min", 0.0))
	var t_max := float(spec.get("t_max", 0.0))
	var min_gap := float(spec.get("min_gap", 0.0))
	var dur: Array = spec.get("dur", [3.0, 5.0])
	var ur: Array = spec.get("u", [0.0, 0.0])
	var vr: Array = spec.get("v", [0.0, 0.0])
	for i in count:
		var placed := false
		for _try in MAX_TRIES:
			var g := LevelDef.GustDef.new()
			g.t0 = rng.randf_range(t_min, t_max)
			g.dur = rng.randf_range(float(dur[0]), float(dur[1]))
			g.u = rng.randf_range(float(ur[0]), float(ur[1]))
			g.v = rng.randf_range(float(vr[0]), float(vr[1]))
			var clear := true
			for other in out:
				if absf(other.t0 - g.t0) < min_gap:
					clear = false
					break
			if clear:
				out.append(g)
				placed = true
				break
		if not placed:
			errors.append("gust %d could not be placed with min_gap %s" % [i, min_gap])
			return []
	out.sort_custom(func(a: LevelDef.GustDef, b: LevelDef.GustDef) -> bool: return a.t0 < b.t0)
	return out

class_name Reveal extends RefCounted

const MAX_TRIES := 1000


# Tick of every reveal moment: one for a single reveal, otherwise the window start, three
# seeded moments and the window end, sorted and at least `moment_min_gap` apart.
static func moment_ticks(level: LevelDef, balance: Balance) -> PackedInt32Array:
	var hz := balance.sim_hz
	var first := roundi(level.reveal * hz)
	var last := roundi((level.reveal + level.window) * hz)
	var out := PackedInt32Array([first])
	if last <= first:
		return out
	var inner := balance.reveal_moments - 2
	var gap := ceili(balance.moment_min_gap * hz)
	var rng := RandomNumberGenerator.new()
	rng.seed = level.seed_value
	for _try in MAX_TRIES:
		var draw: Array[int] = []
		for i in inner:
			draw.append(rng.randi_range(first + 1, last - 1))
		draw.sort()
		if _spaced(first, draw, last, gap):
			out.append_array(PackedInt32Array(draw))
			out.append(last)
			return out
	for i in range(1, inner + 1):
		out.append(first + roundi(float(last - first) * i / (inner + 1)))
	out.append(last)
	return out


static func moments(level: LevelDef, balance: Balance) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for tick in moment_ticks(level, balance):
		out.append(float(tick) / balance.sim_hz)
	return out


static func _spaced(first: int, draw: Array[int], last: int, gap: int) -> bool:
	var prev := first
	for tick in draw:
		if tick - prev < gap:
			return false
		prev = tick
	return last - prev >= gap

class_name Glyphs extends RefCounted

const PATH := "res://data/glyphs.json"

static var _table: Dictionary = {}


static func has_glyph(ch: String) -> bool:
	_ensure()
	return _table.has(ch)


# Strokes of a glyph in grid units, top-left of the glyph box at (0, 0), y down.
static func strokes(ch: String) -> Array[PackedVector2Array]:
	_ensure()
	var out: Array[PackedVector2Array] = []
	out.assign(_table.get(ch, []))
	return out


static func length(ch: String) -> float:
	var total := 0.0
	for stroke in strokes(ch):
		for i in range(1, stroke.size()):
			total += stroke[i - 1].distance_to(stroke[i])
	return total


# Polyline points spaced about `spacing` apart, endpoints and corners included.
static func resample(poly: PackedVector2Array, spacing: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	if poly.is_empty():
		return out
	out.append(poly[0])
	for i in range(1, poly.size()):
		var a := poly[i - 1]
		var b := poly[i]
		var n := maxi(1, roundi(a.distance_to(b) / spacing))
		for k in range(1, n + 1):
			out.append(a.lerp(b, float(k) / n))
	return out


static func _ensure() -> void:
	if not _table.is_empty():
		return
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(PATH)) != OK:
		push_error("glyph table: %s" % json.get_error_message())
		return
	for ch: String in json.data:
		var list: Array[PackedVector2Array] = []
		for stroke: Array in json.data[ch]:
			var poly := PackedVector2Array()
			for pt: Array in stroke:
				poly.append(Vector2(pt[0], pt[1]))
			list.append(poly)
		_table[ch] = list

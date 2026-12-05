class_name Glyphs extends RefCounted

enum Style { PRINT, CURSIVE }

const PATHS := {
	Style.PRINT: "res://data/glyphs.json",
	Style.CURSIVE: "res://data/glyphs_cursive.json",
}

# The lettering every template lookup uses. Changing it affects layouts built afterwards.
static var style := Style.PRINT
static var _tables: Dictionary = {}


# A level word as the player should read it in the current lettering.
static func display(word: String) -> String:
	return word.to_lower() if style == Style.CURSIVE else word


static func has_glyph(ch: String) -> bool:
	return _table().has(ch)


# Strokes of a glyph in grid units, top-left of the glyph box at (0, 0), y down. Cursive
# letters carry joins that reach past the box into the gaps. The lead-in is always kept (it
# is the run-up into the letter); a lead-out with no letter after it is trimmed at the box.
static func strokes(ch: String, joined_right := true) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	out.assign(_table().get(ch, []))
	if style != Style.CURSIVE or out.is_empty() or joined_right:
		return out
	var main := out[0]
	var last := main.size() - 1
	while last > 0 and main[last].x > 4.0:
		last -= 1
	out[0] = main.slice(0, last + 1)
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


static func _table() -> Dictionary:
	if not _tables.has(style):
		_tables[style] = _load(PATHS[style])
	return _tables[style]


static func _load(path: String) -> Dictionary:
	var table := {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		push_error("glyph table %s: %s" % [path, json.get_error_message()])
		return table
	for ch: String in json.data:
		var list: Array[PackedVector2Array] = []
		for stroke: Array in json.data[ch]:
			var poly := PackedVector2Array()
			for pt: Array in stroke:
				poly.append(Vector2(pt[0], pt[1]))
			list.append(poly)
		table[ch] = list
	return table

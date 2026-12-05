class_name WordLayout extends RefCounted

class Slot extends RefCounted:
	var index: int
	var ch: String
	var line: int
	var column: int
	var box: Rect2
	var centre: Vector2
	# Glyph strokes in grid units, fixed when the layout is built.
	var strokes: Array[PackedVector2Array] = []
	# Score samples and glyph segments in pixels, relative to box.position.
	var samples := PackedVector2Array()
	var segments := PackedVector2Array()

var slots: Array[Slot] = []
# The lettering the slots were built with.
var style: Glyphs.Style
var unit: float
var balance: Balance


func _init(level: LevelDef, balance_res: Balance) -> void:
	balance = balance_res
	style = Glyphs.style
	unit = level.glyph_unit if level.glyph_unit > 0.0 else balance.glyph_unit
	var column := 0
	var line := 0
	var word := level.word
	for k in word.length():
		var ch := word[k]
		if ch == "|":
			line += 1
			column = 0
			continue
		if ch == " ":
			column += 1
			continue
		var slot := Slot.new()
		slot.index = slots.size()
		slot.ch = ch
		slot.line = line
		slot.column = column
		slot.box = Rect2(
			level.origin + Vector2(column * balance.letter_pitch, line * balance.line_pitch),
			Vector2(4.0, 6.0) * unit)
		slot.centre = slot.box.get_center()
		var joined_right := k + 1 < word.length() and _is_letter(word[k + 1])
		slot.strokes = Glyphs.strokes(ch, joined_right)
		for stroke in slot.strokes:
			var local := PackedVector2Array()
			for pt in stroke:
				local.append(pt * unit)
			slot.samples.append_array(Glyphs.resample(local, balance.score_sample_spacing))
			for i in range(1, local.size()):
				slot.segments.append(local[i - 1])
				slot.segments.append(local[i])
		slots.append(slot)
		column += 1


static func _is_letter(ch: String) -> bool:
	return ch != " " and ch != "|"


# World-space strokes of a slot, translated by `offset`.
func strokes_world(slot: Slot, offset: Vector2 = Vector2.ZERO) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	var shift := slot.box.position + offset
	for stroke in slot.strokes:
		var world := PackedVector2Array()
		for pt in stroke:
			world.append(shift + pt * unit)
		out.append(world)
	return out

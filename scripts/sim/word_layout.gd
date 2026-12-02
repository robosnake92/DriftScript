class_name WordLayout extends RefCounted

class Slot extends RefCounted:
	var index: int
	var ch: String
	var line: int
	var column: int
	var box: Rect2
	var centre: Vector2
	# Score samples and glyph segments in pixels, relative to box.position.
	var samples := PackedVector2Array()
	var segments := PackedVector2Array()

var slots: Array[Slot] = []
var unit: float
var balance: Balance


func _init(level: LevelDef, balance_res: Balance) -> void:
	balance = balance_res
	unit = level.glyph_unit if level.glyph_unit > 0.0 else balance.glyph_unit
	var column := 0
	var line := 0
	for ch in level.word:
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
		for stroke in Glyphs.strokes(ch):
			var local := PackedVector2Array()
			for pt in stroke:
				local.append(pt * unit)
			slot.samples.append_array(Glyphs.resample(local, balance.score_sample_spacing))
			for i in range(1, local.size()):
				slot.segments.append(local[i - 1])
				slot.segments.append(local[i])
		slots.append(slot)
		column += 1


# World-space strokes of a slot, translated by `offset`.
func strokes_world(slot: Slot, offset: Vector2 = Vector2.ZERO) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	var shift := slot.box.position + offset
	for stroke in Glyphs.strokes(slot.ch):
		var world := PackedVector2Array()
		for pt in stroke:
			world.append(shift + pt * unit)
		out.append(world)
	return out

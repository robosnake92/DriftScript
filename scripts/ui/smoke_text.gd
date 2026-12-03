class_name SmokeText extends Node2D

const SPACING := 4.0
const PITCH_UNITS := 5.5
const LINE_PITCH_UNITS := 8.0
const AGE_S := 4.0
const FULL_BOX := Vector2(4.0, 6.0)

var _view: SmokeView
var _positions := PackedVector2Array()
var _times := PackedFloat32Array()
var _balance: Balance


# Points of a word written from the glyph templates, in writing order, laid out like a level
# word with `unit` pixels per grid unit and `origin` at the top-left of the first glyph.
static func points(word: String, origin: Vector2, unit: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var column := 0
	var line := 0
	for ch in word:
		if ch == "|":
			line += 1
			column = 0
			continue
		if ch == " ":
			column += 1
			continue
		var corner := origin + Vector2(column * PITCH_UNITS, line * LINE_PITCH_UNITS) * unit
		for stroke in Glyphs.strokes(ch):
			var local := PackedVector2Array()
			for pt in stroke:
				local.append(corner + pt * unit)
			out.append_array(Glyphs.resample(local, SPACING))
		column += 1
	return out


# Pixel size of a word's bounding box.
static func extent(word: String, unit: float) -> Vector2:
	var columns := 0
	var lines := 1
	var column := 0
	for ch in word:
		if ch == "|":
			lines += 1
			column = 0
			continue
		column += 1
		columns = maxi(columns, column)
	return Vector2((columns - 1) * PITCH_UNITS + FULL_BOX.x, (lines - 1) * LINE_PITCH_UNITS + FULL_BOX.y) * unit


func setup(word: String, centre: Vector2, unit: float, balance: Balance) -> void:
	_balance = balance
	var origin := centre - extent(word, unit) * 0.5
	_positions = points(word, origin, unit)
	_times.resize(_positions.size())
	_times.fill(-AGE_S)
	_view = SmokeView.new()
	add_child(_view)
	_view.setup(maxi(_positions.size(), 1))
	show_fraction(1.0)


func point_count() -> int:
	return _positions.size()


func point_at(index: int) -> Vector2:
	return _positions[clampi(index, 0, _positions.size() - 1)]


# Draws the first `fraction` of the word, in writing order.
func show_fraction(fraction: float) -> int:
	var n := clampi(roundi(_positions.size() * fraction), 0, _positions.size())
	_view.draw_snapshot(_positions.slice(0, n), _times.slice(0, n), 0.0, _balance)
	return n

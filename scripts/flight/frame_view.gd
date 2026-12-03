class_name FrameView extends Node2D

const BOX_COLOR := Color(0x33 / 255.0, 0x40 / 255.0, 0x4F / 255.0, 0.35)
const GHOST_COLOR := Color(0x33 / 255.0, 0x40 / 255.0, 0x4F / 255.0, 0.18)
const DASH := 4.0

const ARROW_MAX := 36.0
const ARROW_MIN := 2.0

var _layout: WordLayout
var _drift: Array[Vector2] = []


# `drift` is each slot's displacement over the reveal window; empty for single reveals.
func setup(layout: WordLayout, drift: Array[Vector2] = []) -> void:
	_layout = layout
	_drift = drift
	queue_redraw()


func set_alpha(alpha: float) -> void:
	if not is_equal_approx(modulate.a, alpha):
		modulate.a = alpha
	visible = alpha > 0.0


func _draw() -> void:
	for slot in _layout.slots:
		var box := slot.box
		var a := box.position
		var b := Vector2(box.end.x, box.position.y)
		var c := box.end
		var d := Vector2(box.position.x, box.end.y)
		for edge in [[a, b], [b, c], [c, d], [d, a]]:
			draw_dashed_line(edge[0], edge[1], BOX_COLOR, 1.5, DASH)
		for stroke in _layout.strokes_world(slot):
			draw_polyline(stroke, GHOST_COLOR, 3.0, true)
	for i in _drift.size():
		_draw_drift_arrow(_layout.slots[i].box, _drift[i])


func _draw_drift_arrow(box: Rect2, drift: Vector2) -> void:
	var length := drift.length()
	if length < ARROW_MIN:
		return
	var dir := drift / length
	var span := minf(length, ARROW_MAX)
	var start := Vector2(box.get_center().x, box.position.y - 12.0) - dir * span * 0.5
	var tip := start + dir * span
	var side := dir.orthogonal() * 4.0
	draw_line(start, tip, BOX_COLOR, 2.0, true)
	draw_line(tip, tip - dir * 6.0 + side, BOX_COLOR, 2.0, true)
	draw_line(tip, tip - dir * 6.0 - side, BOX_COLOR, 2.0, true)

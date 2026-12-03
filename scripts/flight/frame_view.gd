class_name FrameView extends Node2D

const BOX_COLOR := Color(0x33 / 255.0, 0x40 / 255.0, 0x4F / 255.0, 0.35)
const GHOST_COLOR := Color(0x33 / 255.0, 0x40 / 255.0, 0x4F / 255.0, 0.18)
const DASH := 4.0

var _layout: WordLayout


func setup(layout: WordLayout) -> void:
	_layout = layout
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

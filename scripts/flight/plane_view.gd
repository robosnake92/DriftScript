class_name PlaneView extends Node2D

const PLANE_COLOR := Color("#D9483B")
const TRIM_COLOR := Color("#2E3440")
const GROUND_SHADOW_Y := 640.0
const FUSELAGE := [Vector2(11, 0), Vector2(6, -2.5), Vector2(-8, -2), Vector2(-11, 0), Vector2(-8, 2), Vector2(6, 2.5)]
const WING := [Vector2(3, -2), Vector2(-3, -12), Vector2(-6, -12), Vector2(-3, -2)]
const TAIL := [Vector2(-8, -1), Vector2(-11, -5), Vector2(-12.5, -5), Vector2(-11, -1)]

var _pos := Vector2.ZERO
var _heading := 0.0
var _frame := 0


func pose(pos: Vector2, heading: float) -> void:
	_pos = pos
	_heading = heading
	_frame += 1
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2(_pos.x, GROUND_SHADOW_Y), 0.0, Vector2(1.0, 0.3))
	draw_circle(Vector2.ZERO, 9.0, Color(0, 0, 0, 0.18))
	draw_set_transform(_pos, _heading, Vector2.ONE)
	for sign_y in [1.0, -1.0]:
		draw_colored_polygon(_mirror(WING, sign_y), PLANE_COLOR)
		draw_colored_polygon(_mirror(TAIL, sign_y), PLANE_COLOR)
	draw_colored_polygon(PackedVector2Array(FUSELAGE), PLANE_COLOR)
	var outline := PackedVector2Array(FUSELAGE)
	outline.append(FUSELAGE[0])
	draw_polyline(outline, TRIM_COLOR, 1.2, true)
	var blade := 5.0 if (_frame / 2) % 2 == 0 else 2.0
	draw_line(Vector2(11.5, -blade), Vector2(11.5, blade), TRIM_COLOR, 1.5)


static func _mirror(points: Array, sign_y: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in points:
		out.append(Vector2(p.x, p.y * sign_y))
	return out

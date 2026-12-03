class_name MomentStrip extends Node2D

signal selected(index: int)

const CELL := Vector2(96.0, 56.0)
const GAP := 8.0
const TOP := 470.0

var _scores := PackedFloat32Array()
var _index: int = 0


func show_moments(scores: PackedFloat32Array, index: int) -> void:
	_scores = scores
	_index = index
	visible = scores.size() > 1
	queue_redraw()


func hide_strip() -> void:
	_scores = PackedFloat32Array()
	visible = false


func select(index: int) -> void:
	if _scores.is_empty():
		return
	_index = clampi(index, 0, _scores.size() - 1)
	queue_redraw()
	selected.emit(_index)


func current() -> int:
	return _index


func step(direction: int) -> void:
	select(_index + direction)


func _cell_rect(i: int) -> Rect2:
	var total := _scores.size() * CELL.x + (_scores.size() - 1) * GAP
	return Rect2(Vector2((1280.0 - total) * 0.5 + i * (CELL.x + GAP), TOP), CELL)


func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventMouseButton):
		return
	var click := event as InputEventMouseButton
	if click.button_index != MOUSE_BUTTON_LEFT or not click.pressed:
		return
	for i in _scores.size():
		if _cell_rect(i).has_point(click.position):
			select(i)
			return


func _draw() -> void:
	for i in _scores.size():
		var rect := _cell_rect(i)
		UiStyle.draw_card(self, rect, 100.0)
		var score := _scores[i]
		var colour := UiStyle.HIT if score >= 0.65 else (UiStyle.STAR if score >= 0.45 else UiStyle.GAP)
		var head := rect.position + Vector2(20.0, 20.0)
		draw_circle(head, 5.0, colour)
		draw_rect(Rect2(head + Vector2(-5.0, 8.0), Vector2(10.0, 12.0)), colour)
		draw_string(UiStyle.ui(700), rect.position + Vector2(34.0, 27.0), "%d%%" % roundi(score * 100.0),
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 20, UiStyle.INK)
		if i == _index:
			var y := rect.end.y - 8.0
			draw_line(Vector2(rect.position.x + 10.0, y), Vector2(rect.end.x - 10.0, y), UiStyle.INK, 3.0)

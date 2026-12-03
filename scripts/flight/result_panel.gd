class_name ResultPanel extends Control

signal next_pressed
signal retry_pressed
signal select_pressed

const RECT := Rect2(20.0, 4.0, 1240.0, 54.0)

var _stars: int = 0
var _headline: String = ""
var _legibility: String = ""
var _next: Button


func _ready() -> void:
	theme = UiStyle.theme()
	position = Vector2.ZERO
	size = Vector2(1280.0, 720.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var select := _make_button(Strings.LEVEL_SELECT, 1018.0 - 120.0)
	var retry := _make_button(Strings.RETRY, 1018.0 + 20.0)
	_next = _make_button(Strings.NEXT, 1018.0 + 110.0)
	select.pressed.connect(func() -> void: select_pressed.emit())
	retry.pressed.connect(func() -> void: retry_pressed.emit())
	_next.pressed.connect(func() -> void: next_pressed.emit())
	visible = false


func show_result(result: Legibility.LegibilityResult) -> void:
	_stars = result.stars
	_headline = Strings.result_line(result.stars)
	_legibility = Strings.LEGIBILITY % roundi(result.legibility * 100.0)
	_next.visible = result.stars >= 1
	visible = true
	queue_redraw()


func hide_result() -> void:
	visible = false


func _make_button(text: String, x: float) -> Button:
	var button := Button.new()
	button.text = text
	button.position = Vector2(x, RECT.position.y + 9.0)
	button.size = Vector2(button.get_minimum_size().x, 36.0)
	add_child(button)
	return button


func _draw() -> void:
	UiStyle.draw_card(self, RECT, 18.0)
	for i in 3:
		var centre := Vector2(RECT.position.x + 40.0 + i * 38.0, RECT.position.y + 27.0)
		var color := UiStyle.STAR if i < _stars else Color(UiStyle.INK, 0.15)
		draw_colored_polygon(UiStyle.star_polygon(centre, 15.0), color)
	draw_string(UiStyle.hand(700), Vector2(170.0, RECT.position.y + 37.0), _headline,
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, 34, UiStyle.INK)
	draw_string(UiStyle.ui(700), Vector2(520.0, RECT.position.y + 33.0), _legibility,
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, 20, UiStyle.INK)

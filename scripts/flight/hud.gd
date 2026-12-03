class_name Hud extends Node2D

const WORD_POS := Vector2(28.0, 28.0)
const COUNTDOWN_RIGHT := 1252.0

var _flow: FlightFlow


func setup(flow: FlightFlow) -> void:
	_flow = flow
	queue_redraw()


func _process(_delta: float) -> void:
	if _flow == null:
		return
	visible = _flow.phase != FlightFlow.Phase.RESULT
	modulate.a = _flow.hud_alpha()
	queue_redraw()


func _draw() -> void:
	if _flow == null:
		return
	var word := _flow.level.word.replace("|", " / ")
	draw_string(UiStyle.ui(700), WORD_POS, word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 22, UiStyle.INK)
	var remaining := _flow.seconds_to_next_moment()
	var grown := 1.0 + 0.5 * _flow.hud_emphasis()
	var digits := "%.1f" % remaining if remaining < 10.0 else "%d" % ceili(remaining)
	var size := roundi(44.0 * grown)
	var font := UiStyle.hand(700)
	var baseline := 42.0 + 8.0 * (grown - 1.0) * 2.0
	var width := font.get_string_size(digits, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x
	draw_string(font, Vector2(COUNTDOWN_RIGHT - width, baseline), digits,
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, UiStyle.INK)
	draw_string(UiStyle.ui(), Vector2(0.0, baseline - 6.0), Strings.REVEAL_IN,
		HORIZONTAL_ALIGNMENT_RIGHT, COUNTDOWN_RIGHT - width - 10.0, 15, Color(UiStyle.INK, 0.7))

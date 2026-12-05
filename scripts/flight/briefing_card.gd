class_name BriefingCard extends Control

signal take_off

const RECT := Rect2(340.0, 130.0, 600.0, 400.0)

var _number: String = ""
var _word: String = ""
var _frame: String = ""
var _hint: String = ""
var _timing: String = ""
var _lens: String = ""
var _wind: String = ""
var _button: Button


func _ready() -> void:
	theme = UiStyle.theme()
	size = Vector2(1280.0, 720.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_button = Button.new()
	_button.text = Strings.TAKE_OFF
	_button.size = Vector2(180.0, 46.0)
	_button.position = Vector2(RECT.position.x + (RECT.size.x - 180.0) * 0.5, RECT.end.y - 66.0)
	_button.pressed.connect(func() -> void: take_off.emit())
	add_child(_button)
	_button.grab_focus.call_deferred()


func setup(level: LevelDef) -> void:
	var number := level.level_number()
	_number = Strings.LEVEL_NUMBER % int(number) if number != "00" else ""
	_word = Glyphs.display(level.word).replace("|", "  /  ")
	_frame = Strings.frame(number)
	_hint = Strings.hint(number)
	_timing = Strings.REVEAL_AT % roundi(level.reveal)
	if level.window > 0.0:
		_timing += ", " + Strings.WINDOW % roundi(level.window)
	if level.lens_full:
		_lens = Strings.LENS_FULL
	elif level.lens_seconds > 0.0:
		_lens = Strings.LENS % String.num(level.lens_seconds)
	else:
		_lens = Strings.LENS_NONE
	_wind = Strings.WIND_SUMMARY % _wind_components(level.wind)
	queue_redraw()


static func _wind_components(wind: LevelDef.WindDef) -> String:
	var parts := PackedStringArray()
	if wind.base != Vector2.ZERO:
		parts.append("steady")
	if not wind.shear.is_empty():
		parts.append("shear")
	if not wind.thermals.is_empty():
		parts.append("thermals")
	if not wind.gusts.is_empty():
		parts.append("gusts")
	return ", ".join(parts) if not parts.is_empty() else Strings.WIND_NONE


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.14, 0.2, 0.25))
	UiStyle.draw_card(self, RECT, 30.0)
	var left := RECT.position.x + 40.0
	var width := RECT.size.x - 80.0
	if not _number.is_empty():
		draw_string(UiStyle.ui(700), Vector2(left, RECT.position.y + 42.0), _number,
			HORIZONTAL_ALIGNMENT_LEFT, width, 17, Color(UiStyle.INK, 0.7))
	draw_string(UiStyle.hand(700), Vector2(left, RECT.position.y + 120.0), _word,
		HORIZONTAL_ALIGNMENT_CENTER, width, 64, UiStyle.INK)
	draw_string(UiStyle.ui(), Vector2(left, RECT.position.y + 165.0), _frame,
		HORIZONTAL_ALIGNMENT_CENTER, width, 17, UiStyle.INK)
	if not _hint.is_empty():
		draw_string(UiStyle.ui(600), Vector2(left, RECT.position.y + 200.0), _hint,
			HORIZONTAL_ALIGNMENT_CENTER, width, 15, Color(UiStyle.INK, 0.8))
	var info := UiStyle.ui(600)
	draw_string(info, Vector2(left, RECT.position.y + 255.0), _timing,
		HORIZONTAL_ALIGNMENT_CENTER, width, 17, UiStyle.INK)
	draw_string(info, Vector2(left, RECT.position.y + 285.0), _lens,
		HORIZONTAL_ALIGNMENT_CENTER, width, 17, UiStyle.INK)
	draw_string(info, Vector2(left, RECT.position.y + 315.0), _wind,
		HORIZONTAL_ALIGNMENT_CENTER, width, 17, UiStyle.INK)

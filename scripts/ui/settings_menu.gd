class_name SettingsMenu extends Control

signal closed

const RECT := Rect2(440.0, 180.0, 400.0, 300.0)
const MIN_DB := -40.0

var _volume: HSlider
var _fullscreen: CheckBox
var _cursive: CheckBox
var _back: Button


func _ready() -> void:
	theme = UiStyle.theme()
	process_mode = Node.PROCESS_MODE_ALWAYS
	size = Vector2(1280.0, 720.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_volume = HSlider.new()
	_volume.min_value = 0.0
	_volume.max_value = 1.0
	_volume.step = 0.05
	_volume.position = Vector2(RECT.position.x + 40.0, RECT.position.y + 100.0)
	_volume.size = Vector2(RECT.size.x - 80.0, 24.0)
	_volume.value_changed.connect(_on_volume)
	add_child(_volume)
	_fullscreen = CheckBox.new()
	_fullscreen.text = Strings.FULLSCREEN
	_fullscreen.position = Vector2(RECT.position.x + 40.0, RECT.position.y + 150.0)
	_fullscreen.toggled.connect(_on_fullscreen)
	add_child(_fullscreen)
	_cursive = CheckBox.new()
	_cursive.text = Strings.CURSIVE
	_cursive.position = Vector2(RECT.position.x + 40.0, RECT.position.y + 190.0)
	_cursive.toggled.connect(_on_cursive)
	add_child(_cursive)
	_back = Button.new()
	_back.text = Strings.BACK
	_back.size = Vector2(160.0, 42.0)
	_back.position = Vector2(RECT.position.x + (RECT.size.x - 160.0) * 0.5, RECT.end.y - 62.0)
	_back.pressed.connect(func() -> void: closed.emit())
	add_child(_back)
	visible = false


func open() -> void:
	_volume.set_value_no_signal(db_to_linear(GameFlow.master_volume_db))
	_fullscreen.set_pressed_no_signal(GameFlow.fullscreen)
	_cursive.set_pressed_no_signal(GameFlow.cursive)
	visible = true
	_back.grab_focus()
	queue_redraw()


func _on_volume(value: float) -> void:
	GameFlow.set_master_volume(value)


func _on_fullscreen(on: bool) -> void:
	GameFlow.set_fullscreen(on)


func _on_cursive(on: bool) -> void:
	GameFlow.set_cursive(on)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.14, 0.2, 0.35))
	UiStyle.draw_card(self, RECT, 30.0)
	draw_string(UiStyle.hand(700), RECT.position + Vector2(40.0, 56.0), Strings.SETTINGS,
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, 44, UiStyle.INK)
	draw_string(UiStyle.ui(600), RECT.position + Vector2(40.0, 92.0), Strings.VOLUME,
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, Color(UiStyle.INK, 0.8))

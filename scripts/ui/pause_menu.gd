class_name PauseMenu extends Control

signal pause_requested
signal resume_pressed
signal restart_pressed
signal select_pressed
signal title_pressed

const RECT := Rect2(480.0, 140.0, 320.0, 440.0)
const BUTTON_SIZE := Vector2(240.0, 46.0)

var _settings: SettingsMenu
var _first: Button


func _ready() -> void:
	theme = UiStyle.theme()
	process_mode = Node.PROCESS_MODE_ALWAYS
	size = Vector2(1280.0, 720.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var labels := [Strings.RESUME, Strings.RESTART, Strings.LEVEL_SELECT, Strings.SETTINGS, Strings.QUIT_TO_TITLE]
	for i in labels.size():
		var button := Button.new()
		button.text = labels[i]
		button.size = BUTTON_SIZE
		button.position = Vector2(RECT.position.x + (RECT.size.x - BUTTON_SIZE.x) * 0.5,
			RECT.position.y + 88.0 + i * 62.0)
		button.pressed.connect(_on_button.bind(i))
		add_child(button)
		if i == 0:
			_first = button
	_settings = SettingsMenu.new()
	add_child(_settings)
	_settings.closed.connect(func() -> void: _settings.visible = false)
	visible = false


func open() -> void:
	visible = true
	queue_redraw()
	_first.grab_focus()


func close() -> void:
	_settings.visible = false
	visible = false


func open_settings() -> void:
	_settings.open()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return
	get_viewport().set_input_as_handled()
	if _settings.visible:
		_settings.visible = false
	elif visible:
		resume_pressed.emit()
	else:
		pause_requested.emit()


func _on_button(index: int) -> void:
	match index:
		0:
			resume_pressed.emit()
		1:
			restart_pressed.emit()
		2:
			select_pressed.emit()
		3:
			open_settings()
		4:
			title_pressed.emit()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.14, 0.2, 0.35))
	UiStyle.draw_card(self, RECT, 31.0)
	draw_string(UiStyle.hand(700), RECT.position + Vector2(0.0, 62.0), Strings.PAUSED,
		HORIZONTAL_ALIGNMENT_CENTER, RECT.size.x, 52, UiStyle.INK)

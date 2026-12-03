class_name TitleScreen extends Control

const WRITE_SECONDS := 4.0
const UNIT := 21.0
const LOGO_CENTRE := Vector2(640.0, 215.0)
const BUTTON_SIZE := Vector2(210.0, 48.0)
const BUTTON_Y := 470.0
const CRUISE_CENTRE := Vector2(640.0, 585.0)
const CRUISE_RADIUS := Vector2(430.0, 36.0)
const CRUISE_SPEED := 0.35

var _args := CliArgs.current()
var _text: SmokeText
var _plane: PlaneView
var _wind: WindView
var _wind_field: WindField
var _settings: SettingsMenu
var _clock: float = 0.0
var _buttons: Array[Button] = []


func _ready() -> void:
	theme = UiStyle.theme()
	size = Vector2(1280.0, 720.0)
	var screen := str(_args.get("screen", ""))
	if _args.has("level"):
		GameFlow.start_level.call_deferred(str(_args["level"]))
		return
	if screen == "select":
		GameFlow.go_select.call_deferred()
		return
	if screen == "end":
		GameFlow.go_end.call_deferred()
		return
	var balance := GameFlow.balance
	var sky := SkyView.new()
	add_child(sky)
	sky.setup("sky_morning")
	var backdrop := LevelLoader.load_level("lvl_01_sky", balance).level
	_wind_field = WindField.new(backdrop.wind, balance)
	_wind = WindView.new()
	_wind.motes_only = true
	add_child(_wind)
	_wind.setup(_wind_field, backdrop.wind, balance, 11)
	_text = SmokeText.new()
	add_child(_text)
	_text.setup(Strings.TITLE.to_upper().replace(" ", "|"), LOGO_CENTRE, UNIT, balance)
	_plane = PlaneView.new()
	add_child(_plane)
	_build_buttons()
	_settings = SettingsMenu.new()
	add_child(_settings)
	_settings.closed.connect(func() -> void: _settings.visible = false)
	if _args.has("capture"):
		_clock = WRITE_SECONDS
		if screen == "settings":
			_settings.open()
	_buttons[0].grab_focus.call_deferred()


func _build_buttons() -> void:
	var has_progress := GameFlow.progress.started()
	var labels := [Strings.CONTINUE if has_progress else Strings.START, Strings.LEVEL_SELECT,
		Strings.SETTINGS, Strings.QUIT]
	var gap := 18.0
	var total := labels.size() * BUTTON_SIZE.x + (labels.size() - 1) * gap
	for i in labels.size():
		var button := Button.new()
		button.text = labels[i]
		button.size = BUTTON_SIZE
		button.position = Vector2((1280.0 - total) * 0.5 + i * (BUTTON_SIZE.x + gap), BUTTON_Y)
		button.pressed.connect(_on_button.bind(i))
		add_child(button)
		_buttons.append(button)


func _on_button(index: int) -> void:
	match index:
		0:
			if GameFlow.progress.started():
				GameFlow.continue_game()
			else:
				GameFlow.start_level(GameFlow.progress.order[0])
		1:
			GameFlow.go_select()
		2:
			_settings.open()
		3:
			get_tree().quit()


func _process(delta: float) -> void:
	if _text == null:
		return
	_clock += delta
	_wind.tick(delta, _clock, true)
	var fraction := clampf(_clock / WRITE_SECONDS, 0.0, 1.0)
	var count := _text.show_fraction(fraction)
	if fraction < 1.0 and count > 1:
		var tip := _text.point_at(count - 1)
		_plane.pose(tip, (tip - _text.point_at(count - 2)).angle())
		return
	var phase := (_clock - WRITE_SECONDS) * CRUISE_SPEED
	var here := CRUISE_CENTRE + Vector2(cos(phase) * CRUISE_RADIUS.x, sin(phase * 2.0) * CRUISE_RADIUS.y)
	var ahead := CRUISE_CENTRE + Vector2(cos(phase + 0.01) * CRUISE_RADIUS.x,
		sin((phase + 0.01) * 2.0) * CRUISE_RADIUS.y)
	_plane.pose(here, (ahead - here).angle())

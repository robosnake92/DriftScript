class_name EndScreen extends Control

const UNIT := 20.0
const THANKS_CENTRE := Vector2(640.0, 272.0)
const PLANE_LOOP_CENTRE := Vector2(640.0, 560.0)

var _args := CliArgs.current()
var _text: SmokeText
var _plane: PlaneView
var _wind: WindView
var _clock: float = 0.0


func _ready() -> void:
	theme = UiStyle.theme()
	size = Vector2(1280.0, 720.0)
	var balance := GameFlow.balance
	var sky := SkyView.new()
	add_child(sky)
	sky.setup("sky_dusk")
	var backdrop := LevelLoader.load_level("lvl_13_hooray", balance).level
	_wind = WindView.new()
	_wind.motes_only = true
	add_child(_wind)
	_wind.setup(WindField.new(backdrop.wind, balance), backdrop.wind, balance, 13)
	_text = SmokeText.new()
	add_child(_text)
	_text.setup(Strings.END_THANKS, THANKS_CENTRE, UNIT, balance)
	_plane = PlaneView.new()
	add_child(_plane)
	add_child(UiStyle.caption(Strings.END_TITLE, 18.0, UiStyle.hand(700), 64))
	add_child(UiStyle.caption(Strings.END_STARS % GameFlow.progress.total_stars(), 450.0,
		UiStyle.ui(800), 32))
	var back := Button.new()
	back.text = Strings.END_BACK
	back.size = Vector2(220.0, 48.0)
	back.position = Vector2(530.0, 610.0)
	back.pressed.connect(GameFlow.go_title)
	add_child(back)
	back.grab_focus.call_deferred()
	if _args.has("capture"):
		_clock = TitleScreen.WRITE_SECONDS


func _process(delta: float) -> void:
	_clock += delta
	_wind.tick(delta, _clock, true)
	var fraction := clampf(_clock / TitleScreen.WRITE_SECONDS, 0.0, 1.0)
	var count := _text.show_fraction(fraction)
	if fraction < 1.0 and count > 1:
		var tip := _text.point_at(count - 1)
		_plane.pose(tip, (tip - _text.point_at(count - 2)).angle())
		return
	var phase := (_clock - TitleScreen.WRITE_SECONDS) * 0.4
	var here := PLANE_LOOP_CENTRE + Vector2(cos(phase) * 380.0, sin(phase * 2.0) * 30.0)
	var ahead := PLANE_LOOP_CENTRE + Vector2(cos(phase + 0.01) * 380.0, sin((phase + 0.01) * 2.0) * 30.0)
	_plane.pose(here, (ahead - here).angle())


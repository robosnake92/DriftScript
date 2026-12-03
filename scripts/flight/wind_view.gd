class_name WindView extends Node2D

const BAND_EAST := Color(1.0, 1.0, 1.0, 0.07)
const BAND_WEST := Color(0x2E / 255.0, 0x34 / 255.0, 0x40 / 255.0, 0.05)
const THERMAL := Color("#FFE3B0")
const THERMAL_ALPHA := 0.18
const CHEVRON_ALPHA := 0.7
const MOTE := Color(1.0, 1.0, 1.0, 0.45)
const MOTE_RADIUS := 1.5
const MOTE_MAX_AGE := 6.0
const MOTE_FADE_IN := 0.6
const MOTE_TAIL_S := 0.5
const MOTE_TAIL_MAX := 22.0
const LABEL_X := 28.0
const LABEL_SIZE := 15
const COLUMN_STRIPS := 14
const CHEVRON_SPACING := 56.0
const CHEVRON_SIZE := 7.0

class Band extends RefCounted:
	var top: float
	var bottom: float
	var speed: float

var _wind: WindField
var _def: LevelDef.WindDef
var _area: Rect2
var _bands: Array[Band] = []
var _rng := RandomNumberGenerator.new()
var _mote_pos := PackedVector2Array()
var _mote_age := PackedFloat32Array()
var _clock: float = 0.0
var _time: float = 0.0
var _running: bool = true
# Menus draw only the drifting motes.
var motes_only: bool = false
var ink: Color = UiStyle.INK


func setup(wind: WindField, def: LevelDef.WindDef, balance: Balance, seed_value: int) -> void:
	_wind = wind
	_def = def
	_area = balance.airspace
	_rng.seed = seed_value + 7919
	_bands = bands_for(def, _area)
	_mote_pos.resize(balance.mote_count)
	_mote_age.resize(balance.mote_count)
	for i in balance.mote_count:
		_respawn(i)
		_mote_age[i] = _rng.randf_range(0.0, MOTE_MAX_AGE)


# Constant-speed regions of the shear profile, labelled with the speed at their altitude.
static func bands_for(def: LevelDef.WindDef, area: Rect2) -> Array[Band]:
	var out: Array[Band] = []
	if def.shear.is_empty():
		if def.base != Vector2.ZERO:
			out.append(_band(area.position.y, area.end.y, def.base.x))
		return out
	var knots := def.shear
	out.append(_band(area.position.y, minf(knots[0].x, area.end.y), def.base.x + knots[0].y))
	for i in range(1, knots.size()):
		if is_equal_approx(knots[i].y, knots[i - 1].y):
			out.append(_band(knots[i - 1].x, knots[i].x, def.base.x + knots[i].y))
	var last := knots[knots.size() - 1]
	out.append(_band(maxf(last.x, area.position.y), area.end.y, def.base.x + last.y))
	return out


static func _band(top: float, bottom: float, speed: float) -> Band:
	var band := Band.new()
	band.top = top
	band.bottom = bottom
	band.speed = speed
	return band


# Advances the motes with the wind at the sim's current time.
func tick(delta: float, sim_time: float, running: bool) -> void:
	_clock += delta
	_time = sim_time
	_running = running
	if running and _wind != null:
		for i in _mote_pos.size():
			_mote_pos[i] += _wind.at(_mote_pos[i], sim_time) * delta
			_mote_age[i] += delta
			if _mote_age[i] > MOTE_MAX_AGE or not _area.has_point(_mote_pos[i]):
				_respawn(i)
	queue_redraw()


func _respawn(i: int) -> void:
	_mote_pos[i] = Vector2(
		_rng.randf_range(_area.position.x, _area.end.x),
		_rng.randf_range(_area.position.y, _area.end.y))
	_mote_age[i] = 0.0


func _draw() -> void:
	if _def == null:
		return
	for band in [] if motes_only else _bands:
		var color := BAND_EAST if band.speed >= 0.0 else BAND_WEST
		draw_rect(Rect2(_area.position.x, band.top, _area.size.x, band.bottom - band.top), color)
		_draw_speed_label(Vector2(LABEL_X, band.top + 20.0), band.speed)
	for th in [] if motes_only else _def.thermals:
		_draw_thermal(th)
	for i in _mote_pos.size():
		_draw_mote(i)


func _draw_mote(i: int) -> void:
	var p := _mote_pos[i]
	var w := _wind.at(p, _time)
	var tail := minf(w.length() * MOTE_TAIL_S, MOTE_TAIL_MAX)
	var fade := minf(_mote_age[i] / MOTE_FADE_IN, 1.0)
	var color := Color(MOTE, MOTE.a * fade)
	if tail > 0.5:
		draw_line(p, p - w.normalized() * tail, Color(color, color.a * 0.6), 1.5, true)
	draw_circle(p, MOTE_RADIUS, color)


func _draw_speed_label(at: Vector2, speed: float) -> void:
	var colour := Color(ink, 0.7)
	var direction := 1.0 if speed >= 0.0 else -1.0
	var centre := at + Vector2(10.0, -5.0)
	_arrow(centre, Vector2(direction, 0.0), 9.0, colour)
	draw_string(UiStyle.ui(600), at + Vector2(26.0, 0.0), Strings.WIND_SPEED % roundi(absf(speed)),
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, LABEL_SIZE, colour)


func _arrow(centre: Vector2, dir: Vector2, half: float, colour: Color) -> void:
	var tip := centre + dir * half
	var tail := centre - dir * half
	var side := dir.orthogonal() * 4.0
	draw_line(tail, tip, colour, 2.0, true)
	draw_line(tip, tip - dir * 5.0 + side, colour, 2.0, true)
	draw_line(tip, tip - dir * 5.0 - side, colour, 2.0, true)


func _draw_thermal(th: LevelDef.ThermalDef) -> void:
	var strip_w := 4.0 * th.sigma / COLUMN_STRIPS
	for k in COLUMN_STRIPS:
		var x0 := th.x - 2.0 * th.sigma + k * strip_w
		var d := (x0 + strip_w * 0.5 - th.x) / th.sigma
		var alpha := THERMAL_ALPHA * exp(-d * d)
		draw_rect(Rect2(x0, th.top, strip_w + 0.5, th.bottom - th.top), Color(THERMAL, alpha))
	var ramp := 40.0
	for lane in [-0.55, 0.0, 0.55]:
		var x: float = th.x + lane * th.sigma
		var strength := exp(-lane * lane)
		var offset := fposmod(_clock * th.lift, CHEVRON_SPACING)
		var y := th.bottom - offset
		while y > th.top:
			var edge := minf(minf((y - th.top) / ramp, (th.bottom - y) / ramp), 1.0)
			if edge > 0.0:
				var colour := Color(THERMAL, CHEVRON_ALPHA * strength * edge)
				var tip := Vector2(x, y - CHEVRON_SIZE * 0.5)
				draw_line(tip, tip + Vector2(-CHEVRON_SIZE, CHEVRON_SIZE), colour, 2.0, true)
				draw_line(tip, tip + Vector2(CHEVRON_SIZE, CHEVRON_SIZE), colour, 2.0, true)
			y -= CHEVRON_SPACING
	var label_colour := Color(ink, 0.7)
	var at := Vector2(th.x - 22.0, th.top - 8.0)
	_arrow(at + Vector2(6.0, -5.0), Vector2.UP, 8.0, label_colour)
	draw_string(UiStyle.ui(600), at + Vector2(18.0, 0.0), "%d" % roundi(th.lift),
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, LABEL_SIZE, label_colour)

class_name CrowdView extends Node2D

const PALETTE: Array[Color] = [Color("#3B3F52"), Color("#7A5C61"), Color("#5C7A6B"), Color("#8A7A55")]
const RADIUS := 3.0
const BAND_Y := Vector2(628.0, 704.0)
const BAND_X := Vector2(30.0, 1250.0)
const CLUSTER_COUNT := 9
const LOOK_FRACTION := 0.6
const LIFT := 2.0
const WAVE_SPEED := 900.0

var _count: int
var _base := PackedVector2Array()
var _color: Array[Color] = []
var _phase := PackedFloat32Array()
var _roll := PackedFloat32Array()
var _look_until := PackedFloat32Array()
var _clock: float = 0.0
var _stars: int = -1
var _react_start: float = 0.0
var _seed: int


func setup(level_seed: int, count: int) -> void:
	_seed = level_seed
	_count = count
	reset()


func reset() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	var centres := PackedFloat32Array()
	for k in CLUSTER_COUNT:
		centres.append(rng.randf_range(BAND_X.x + 60.0, BAND_X.y - 60.0))
	_base.clear()
	_color.clear()
	_phase.resize(_count)
	_roll.resize(_count)
	_look_until.resize(_count)
	for i in _count:
		var cx := centres[rng.randi() % CLUSTER_COUNT]
		var x := clampf(cx + rng.randfn(0.0, 55.0), BAND_X.x, BAND_X.y)
		_base.append(Vector2(x, rng.randf_range(BAND_Y.x, BAND_Y.y)))
		_color.append(PALETTE[rng.randi() % PALETTE.size()])
		_phase[i] = rng.randf() * TAU
		_roll[i] = rng.randf()
		_look_until[i] = -1.0
	_clock = 0.0
	_stars = -1
	queue_redraw()


# A group of dots looks up for a moment; `index` picks a different group per moment.
func look_up(index: int, seconds: float = 2.5) -> void:
	for i in _count:
		if fposmod(_roll[i] + index * 0.37, 1.0) < LOOK_FRACTION:
			_look_until[i] = _clock + seconds
	queue_redraw()


func react(stars: int) -> void:
	_stars = stars
	_react_start = _clock
	queue_redraw()


func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()


func _draw() -> void:
	for i in _count:
		var p := _base[i]
		var color := _color[i]
		p.x += sin(_clock * 0.6 + _phase[i]) * 1.5
		if _clock < _look_until[i]:
			p.y -= LIFT
			color = color.lightened(0.35)
		if _stars >= 0:
			var reaction := _reaction(i)
			p.y += reaction.y
			color = color.darkened(reaction.x) if reaction.x > 0.0 else color.lightened(-reaction.x)
		draw_circle(p, RADIUS, color)


# Returns (shade, y offset): positive shade darkens, negative brightens.
func _reaction(i: int) -> Vector2:
	var t := _clock - _react_start
	match _stars:
		0:
			return Vector2(0.25, 1.0) if _roll[i] < 0.25 else Vector2.ZERO
		1:
			return Vector2(-0.2, -absf(sin(t * 6.0 + _phase[i])) * 2.5) if _roll[i] < 0.34 else Vector2.ZERO
		2:
			return Vector2(-0.25, -absf(sin(t * 6.0 + _phase[i])) * 3.0) if _roll[i] < 0.7 else Vector2.ZERO
	var wave_front := t * WAVE_SPEED
	var behind := wave_front - (_base[i].x - BAND_X.x)
	if behind < 0.0 or behind > 500.0:
		return Vector2.ZERO
	return Vector2(-0.3, -sin(behind / 500.0 * PI) * 7.0)

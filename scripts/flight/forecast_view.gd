class_name ForecastView extends Node2D

const COLOR := Color("#F2A541")
const RING_RADIUS := 9.0
const DOT_RADIUS := 2.0
const TRAIL_SPACING := 6.0
const TRAIL_ALPHA := 0.6
const UPDATE_EVERY_TICKS := 3
const FOLLOW_RATE := 25.0

# Bumped on every forecast integration; lets tests measure the update rate.
var update_count: int = 0
var marker := Vector2.ZERO
var marker_on: bool = false

var _shown := Vector2.ZERO
var _trail: Array[PackedVector2Array] = []
var _tail_points := PackedVector2Array()
var _tail_times := PackedFloat32Array()
var _last_count: int = 0
var _was_emitting: bool = false
var _was_on: bool = false


func reset() -> void:
	update_count = 0
	marker_on = false
	_trail.clear()
	_tail_points.clear()
	_tail_times.clear()
	_last_count = 0
	_was_emitting = false
	_was_on = false
	queue_redraw()


# Drops the trail of the stroke the sim just rewound.
func on_undo(sim: FlightSim) -> void:
	if not _trail.is_empty():
		_trail.pop_back()
	_last_count = sim.smoke.count()
	_was_emitting = false
	_was_on = false
	_tail_points.clear()
	_tail_times.clear()
	queue_redraw()


# Called once per sim tick, after the step.
func on_tick(sim: FlightSim) -> void:
	var level := sim.level
	var live := sim.outcome == FlightSim.Outcome.RUNNING and sim.tick < sim.moment_ticks[0]
	var emitting := sim.smoke.count() > _last_count
	_last_count = sim.smoke.count()
	var held := sim.lens_active
	marker_on = live and (level.lens_full or held)
	if not live:
		_was_emitting = false
		return
	var trace := level.lens_full and emitting
	if marker_on and (trace or sim.tick % UPDATE_EVERY_TICKS == 0):
		marker = Forecast.point(sim.wind, sim.plane.pos, sim.time(), sim.first_moment_time(),
			sim.balance.forecast_dt)
		update_count += 1
		if trace:
			if not _was_emitting or _trail.is_empty():
				_trail.append(PackedVector2Array())
			_trail[_trail.size() - 1].append(marker)
		if held:
			_record_tail(sim.time(), sim.balance.lens_tail_s)
		if not _was_on:
			_shown = marker
	_was_emitting = emitting
	if not held:
		_tail_points.clear()
		_tail_times.clear()
	_was_on = marker_on
	queue_redraw()


func _process(delta: float) -> void:
	if marker_on:
		_shown = _shown.lerp(marker, 1.0 - exp(-FOLLOW_RATE * delta))
		queue_redraw()


static func _dotted(stroke: PackedVector2Array) -> PackedVector2Array:
	var dots := PackedVector2Array()
	if stroke.is_empty():
		return dots
	dots.append(stroke[0])
	var carried := 0.0
	for i in range(1, stroke.size()):
		var a := stroke[i - 1]
		var b := stroke[i]
		var length := a.distance_to(b)
		var at := TRAIL_SPACING - carried
		while at <= length:
			dots.append(a.lerp(b, at / length))
			at += TRAIL_SPACING
		carried = length - (at - TRAIL_SPACING)
	return dots


func _record_tail(now: float, span: float) -> void:
	_tail_points.append(marker)
	_tail_times.append(now)
	while not _tail_times.is_empty() and now - _tail_times[0] > span:
		_tail_points.remove_at(0)
		_tail_times.remove_at(0)


func _draw() -> void:
	for stroke in _trail:
		for p in _dotted(stroke):
			draw_circle(p, DOT_RADIUS, Color(COLOR, TRAIL_ALPHA))
	if not marker_on:
		return
	for i in range(1, _tail_points.size()):
		var fade := float(i) / _tail_points.size()
		draw_line(_tail_points[i - 1], _tail_points[i], Color(COLOR, 0.6 * fade), 2.0, true)
	draw_arc(_shown, RING_RADIUS, 0.0, TAU, 32, COLOR, 2.0, true)
	draw_circle(_shown, DOT_RADIUS, COLOR)

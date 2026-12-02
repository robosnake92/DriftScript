class_name FlightSim extends RefCounted

enum Outcome { RUNNING, FINISHED }

var level: LevelDef
var balance: Balance
var wind: WindField
var plane: PlaneState
var smoke: SmokeField
var tick: int = 0
var outcome: Outcome = Outcome.RUNNING

var _smoke_was_on: bool = false
var _first_moment_tick: int
var _end_tick: int


func _init(level_def: LevelDef, balance_res: Balance) -> void:
	level = level_def
	balance = balance_res
	wind = WindField.new(level.wind, balance)
	plane = PlaneState.new(level.start, deg_to_rad(level.start_heading_deg))
	smoke = SmokeField.new(balance.max_particles)
	_first_moment_tick = _to_tick(level.reveal)
	_end_tick = _to_tick(level.end_time())


func dt() -> float:
	return 1.0 / balance.sim_hz


func time() -> float:
	return tick * dt()


func first_moment_time() -> float:
	return _first_moment_tick * dt()


func end_time() -> float:
	return _end_tick * dt()


func step(input: SimInput) -> Array[SimEvent]:
	var events: Array[SimEvent] = []
	if outcome != Outcome.RUNNING:
		return events
	plane.step(input.cursor, dt(), balance)
	smoke.advect(wind, time(), dt())
	var next_tick := tick + 1
	var writing := input.smoke and next_tick < _first_moment_tick
	if writing:
		if not _smoke_was_on:
			events.append(SimEvent.new(SimEvent.Kind.STROKE_START, tick))
		smoke.emit(plane.pos, next_tick * dt())
	elif _smoke_was_on:
		events.append(SimEvent.new(SimEvent.Kind.STROKE_END, tick))
	_smoke_was_on = writing
	tick = next_tick
	if tick == _first_moment_tick:
		events.append(SimEvent.new(SimEvent.Kind.REVEAL_MOMENT, tick))
	if tick >= _end_tick:
		outcome = Outcome.FINISHED
		events.append(SimEvent.new(SimEvent.Kind.FINISHED, tick))
	return events


func _to_tick(seconds: float) -> int:
	return roundi(seconds * balance.sim_hz)

class_name FlightSim extends RefCounted

enum Outcome { RUNNING, FINISHED }

var level: LevelDef
var balance: Balance
var wind: WindField
var plane: PlaneState
var smoke: SmokeField
var tick: int = 0
var outcome: Outcome = Outcome.RUNNING
var layout: WordLayout
var moment_ticks: PackedInt32Array
var moments: Array[Legibility.MomentReport] = []
# Particle positions at each scored moment; emission stops at the first moment, so emit times
# never change afterwards.
var moment_positions: Array[PackedVector2Array] = []
var result: Legibility.LegibilityResult
# Lens budget in ticks; `lens_active` is true on ticks where the lens was held with budget left.
var lens_total_ticks: int = 0
var lens_ticks_left: int = 0
var lens_active: bool = false

var _snapshots: Array[Snapshot] = []
var _smoke_was_on: bool = false
var _first_moment_tick: int
var _end_tick: int
var _thresholds: PackedFloat32Array


# Sim state at the start of a stroke. The lens budget is deliberately not part of it.
class Snapshot extends RefCounted:
	var tick: int
	var plane: PlaneState
	var positions: PackedVector2Array
	var emit_times: PackedFloat32Array


func _init(level_def: LevelDef, balance_res: Balance) -> void:
	level = level_def
	balance = balance_res
	wind = WindField.new(level.wind, balance)
	plane = PlaneState.new(level.start, deg_to_rad(level.start_heading_deg))
	smoke = SmokeField.new(balance.max_particles)
	layout = WordLayout.new(level, balance)
	moment_ticks = Reveal.moment_ticks(level, balance)
	_first_moment_tick = moment_ticks[0]
	_end_tick = moment_ticks[moment_ticks.size() - 1]
	_thresholds = level.stars if not level.stars.is_empty() else balance.star_thresholds
	if not level.lens_full:
		lens_total_ticks = roundi(level.lens_seconds * balance.sim_hz)
	lens_ticks_left = lens_total_ticks


func dt() -> float:
	return 1.0 / balance.sim_hz


func time() -> float:
	return tick * dt()


func first_moment_time() -> float:
	return _first_moment_tick * dt()


func end_time() -> float:
	return _end_tick * dt()


func snapshot_count() -> int:
	return _snapshots.size()


func lens_fraction() -> float:
	return float(lens_ticks_left) / lens_total_ticks if lens_total_ticks > 0 else 0.0


func step(input: SimInput) -> Array[SimEvent]:
	var events: Array[SimEvent] = []
	if outcome != Outcome.RUNNING:
		return events
	if input.undo and tick < _first_moment_tick:
		if _undo():
			events.append(SimEvent.new(SimEvent.Kind.UNDO, tick))
			lens_active = false
			return events
	lens_active = input.lens and lens_ticks_left > 0
	if lens_active:
		lens_ticks_left -= 1
	var next_tick := tick + 1
	var writing := input.smoke and next_tick < _first_moment_tick
	if writing and not _smoke_was_on:
		_push_snapshot()
	plane.step(input.cursor, dt(), balance)
	smoke.advect(wind, time(), dt())
	if writing:
		if not _smoke_was_on:
			events.append(SimEvent.new(SimEvent.Kind.STROKE_START, tick))
		smoke.emit(plane.pos, next_tick * dt())
	elif _smoke_was_on:
		events.append(SimEvent.new(SimEvent.Kind.STROKE_END, tick))
	_smoke_was_on = writing
	tick = next_tick
	if moment_ticks.has(tick):
		_score_moment()
		events.append(SimEvent.new(SimEvent.Kind.REVEAL_MOMENT, tick))
	if tick >= _end_tick:
		outcome = Outcome.FINISHED
		result = Legibility.summarise(moments, _thresholds)
		events.append(SimEvent.new(SimEvent.Kind.FINISHED, tick))
	return events


func _score_moment() -> void:
	var t := time()
	var offsets := Legibility.zero_offsets(layout)
	if tick != _first_moment_tick:
		offsets = Legibility.slot_offsets(layout, wind, first_moment_time(), t, balance)
	var snapshot := smoke.positions.duplicate()
	moment_positions.append(snapshot)
	moments.append(Legibility.score_moment(
		layout, snapshot, smoke.emit_times.duplicate(), t, offsets, balance))


func _push_snapshot() -> void:
	var snap := Snapshot.new()
	snap.tick = tick
	snap.plane = plane.copy()
	snap.positions = smoke.positions.duplicate()
	snap.emit_times = smoke.emit_times.duplicate()
	_snapshots.append(snap)
	if _snapshots.size() > balance.max_snapshots:
		_snapshots.remove_at(0)


func _undo() -> bool:
	if _snapshots.is_empty():
		return false
	var snap: Snapshot = _snapshots.pop_back()
	tick = snap.tick
	plane = snap.plane
	smoke.positions = snap.positions
	smoke.emit_times = snap.emit_times
	_smoke_was_on = false
	return true

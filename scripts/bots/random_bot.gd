class_name RandomBot extends Bot

var _rng := RandomNumberGenerator.new()
var _area: Rect2
var _hz: int
var _target: Vector2
var _retarget_tick := 0
var _smoke := false
var _smoke_toggle_tick := 0


func _init(seed_value: int, balance: Balance, start: Vector2) -> void:
	_rng.seed = seed_value
	_area = balance.airspace
	_hz = balance.sim_hz
	_target = start


func input_for(sim: FlightSim) -> SimInput:
	if sim.tick >= _retarget_tick:
		_target = Vector2(
			_rng.randf_range(_area.position.x - 100.0, _area.end.x + 100.0),
			_rng.randf_range(_area.position.y - 100.0, _area.end.y + 100.0))
		_retarget_tick = sim.tick + roundi(_rng.randf_range(0.5, 2.0) * _hz)
	if sim.tick >= _smoke_toggle_tick:
		_smoke = not _smoke
		_smoke_toggle_tick = sim.tick + roundi(_rng.randf_range(0.5, 3.0) * _hz)
	var input := SimInput.make(_target, _smoke)
	input.lens = _rng.randf() < 0.1
	input.undo = _rng.randf() < 0.01
	return input

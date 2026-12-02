class_name SolverBot extends Bot

var _plan: Plan
var _lookahead: int
var _delay_ticks: int
var _wobble_px: float
var _wobble_hz: float
var _dt: float


# `delay_s` and `wobble_px` turn the planned path into a sloppy flight.
func _init(plan_to_fly: Plan, balance: Balance, delay_s: float = 0.0, wobble_px: float = 0.0) -> void:
	_plan = plan_to_fly
	_lookahead = balance.solver_lookahead_ticks
	_delay_ticks = roundi(delay_s * balance.sim_hz)
	_wobble_px = wobble_px
	_wobble_hz = balance.sloppy_wobble_hz
	_dt = 1.0 / balance.sim_hz


func input_for(sim: FlightSim) -> SimInput:
	var last := _plan.size() - 1
	var aim := clampi(sim.tick + _lookahead - _delay_ticks, 0, last)
	var cursor := _plan.cursor[aim]
	if _wobble_px > 0.0:
		var phase := TAU * _wobble_hz * sim.tick * _dt
		cursor += Vector2(sin(phase), cos(phase * 1.3)) * _wobble_px
	var emit := clampi(sim.tick + 1 - _delay_ticks, 0, last)
	return SimInput.make(cursor, _plan.smoke[emit] == 1)


func plan_late() -> bool:
	return _plan.late


func plan_out_of_airspace() -> bool:
	return _plan.out_of_airspace

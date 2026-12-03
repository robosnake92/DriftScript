class_name FlightFlow extends RefCounted

# Attempt state around a FlightSim: briefing, flight, the reveal sequence and the result.
# Node-free so the flow can be tested without a scene.

enum Phase { BRIEFING, FLYING, REVEAL, RESULT }

const FRAME_FADE_S := 0.6
const REVEAL_HOLD_S := 1.4
const OVERLAY_FADE_S := 0.4
const HUD_LEAD_S := 3.0
const HUD_MIN_ALPHA := 0.4

var level: LevelDef
var balance: Balance
var sim: FlightSim
var phase: Phase = Phase.BRIEFING
# Seconds since the first reveal moment; negative before it.
var reveal_clock: float = -1.0
var result_age: float = 0.0

var _hold: float = 0.0


func _init(level_def: LevelDef, balance_res: Balance) -> void:
	level = level_def
	balance = balance_res
	sim = FlightSim.new(level, balance)


func take_off() -> void:
	if phase == Phase.BRIEFING:
		phase = Phase.FLYING


func restart() -> void:
	sim = FlightSim.new(level, balance)
	phase = Phase.FLYING
	reveal_clock = -1.0
	result_age = 0.0
	_hold = 0.0


func step(input: SimInput) -> Array[SimEvent]:
	if phase != Phase.FLYING:
		return []
	if reveal_clock >= 0.0:
		reveal_clock += sim.dt()
	var events := sim.step(input)
	for event in events:
		if event.kind == SimEvent.Kind.REVEAL_MOMENT and reveal_clock < 0.0:
			reveal_clock = 0.0
		elif event.kind == SimEvent.Kind.FINISHED:
			phase = Phase.REVEAL
	return events


# Presentation clock for the sequence after the sim has finished.
func advance(delta: float) -> void:
	if phase == Phase.FLYING or phase == Phase.BRIEFING:
		return
	reveal_clock += delta
	if phase == Phase.REVEAL:
		_hold += delta
		if _hold >= REVEAL_HOLD_S:
			phase = Phase.RESULT
	else:
		result_age += delta


func skip_to_result() -> void:
	phase = Phase.RESULT
	reveal_clock = FRAME_FADE_S
	result_age = OVERLAY_FADE_S


func frame_alpha() -> float:
	if reveal_clock < 0.0:
		return 1.0
	return 1.0 - clampf(reveal_clock / FRAME_FADE_S, 0.0, 1.0)


func overlay_alpha() -> float:
	if phase != Phase.RESULT:
		return 0.0
	return clampf(result_age / OVERLAY_FADE_S, 0.0, 1.0)


# Seconds to the next reveal moment, zero once the last one has passed.
func seconds_to_next_moment() -> float:
	for moment_tick in sim.moment_ticks:
		if moment_tick > sim.tick:
			return (moment_tick - sim.tick) * sim.dt()
	return 0.0


# 0 far from a moment, 1 at the moment.
func hud_emphasis() -> float:
	if phase == Phase.BRIEFING:
		return 0.0
	if phase != Phase.FLYING:
		return 1.0
	return 1.0 - clampf(seconds_to_next_moment() / HUD_LEAD_S, 0.0, 1.0)


func hud_alpha() -> float:
	return lerpf(1.0, HUD_MIN_ALPHA, hud_emphasis())

extends TestCase

var _balance := Balance.load_default()


func _level(wind: LevelDef.WindDef, reveal: float) -> LevelDef:
	var lv := LevelDef.new()
	lv.id = "lvl_00_test"
	lv.word = "HI"
	lv.reveal = reveal
	lv.start = Vector2(300, 300)
	lv.wind = wind
	return lv


func _hover(sim: FlightSim, smoke: bool) -> void:
	sim.step(SimInput.make(Vector2(300, 100), smoke))


func test_emission_rate() -> void:
	var sim := FlightSim.new(_level(LevelDef.WindDef.new(), 10.0), _balance)
	for i in 90:
		_hover(sim, true)
	for i in 30:
		_hover(sim, false)
	check_eq(sim.smoke.count(), 90, "3 s of smoke is 90 particles")
	check_near(sim.smoke.emit_times[0], 1.0 / 30.0, 1e-6, "first emit time")


func test_base_wind_displacement() -> void:
	var wind := LevelDef.WindDef.new()
	wind.base = Vector2(12, 0)
	var sim := FlightSim.new(_level(wind, 12.0), _balance)
	var emitted_at := Vector2.ZERO
	for i in 300:
		_hover(sim, true)
		if sim.tick == 30:
			emitted_at = sim.smoke.positions[29]
			check_near(sim.smoke.emit_times[29], 1.0, 1e-6, "particle 29 is emitted at t = 1")
	check_eq(sim.time(), 10.0, "clock at 10 s")
	var shift := sim.smoke.positions[29] - emitted_at
	check_near(shift.x, 12.0 * 9.0, 0.01, "downwind displacement")
	check_near(shift.y, 0.0, 0.01, "no cross-wind displacement")


func test_pure_shear_keeps_altitude() -> void:
	var wind := LevelDef.WindDef.new()
	wind.shear = [Vector2(200, 18), Vector2(400, -6)]
	var sim := FlightSim.new(_level(wind, 12.0), _balance)
	var emitted_y := PackedFloat32Array()
	for i in 300:
		sim.step(SimInput.make(Vector2(300 + 200 * sin(i * 0.05), 300 + 150 * cos(i * 0.03)), true))
		emitted_y.append(sim.smoke.positions[sim.smoke.count() - 1].y)
	var worst := 0.0
	for i in sim.smoke.count():
		worst = maxf(worst, absf(sim.smoke.positions[i].y - emitted_y[i]))
	check_near(worst, 0.0, 1e-3, "y drift in pure shear")


func test_determinism() -> void:
	var a := _run_scripted()
	var b := _run_scripted()
	check_eq(a.smoke.count(), b.smoke.count(), "particle count")
	check(a.smoke.count() > 500, "enough particles to make the comparison meaningful")
	check(a.smoke.positions == b.smoke.positions, "identical position arrays")
	check(a.smoke.emit_times == b.smoke.emit_times, "identical emit times")
	check(a.plane.pos == b.plane.pos, "identical plane position")


func _run_scripted() -> FlightSim:
	var level := LevelLoader.load_level("lvl_00_mixed", _balance).level
	level.reveal = 31.0
	var sim := FlightSim.new(level, _balance)
	for i in 900:
		var t := i / 30.0
		var cursor := Vector2(640 + 400 * sin(t * 0.7), 300 + 200 * cos(t * 0.5))
		sim.step(SimInput.make(cursor, fmod(t, 4.0) < 3.0))
	return sim


func test_smoke_stops_at_reveal() -> void:
	var sim := FlightSim.new(_level(LevelDef.WindDef.new(), 2.0), _balance)
	var events: Array[SimEvent] = []
	for i in 120:
		events.append_array(sim.step(SimInput.make(Vector2(300, 100), true)))
	check_eq(sim.smoke.count(), 59, "no smoke from the reveal tick on")
	check_eq(sim.outcome, FlightSim.Outcome.FINISHED, "outcome at the reveal")
	var kinds := PackedInt32Array()
	for e in events:
		kinds.append(e.kind)
	check(kinds.has(SimEvent.Kind.REVEAL_MOMENT), "reveal event")
	check(kinds.has(SimEvent.Kind.FINISHED), "finished event")
	var tick_before := sim.tick
	sim.step(SimInput.new())
	check_eq(sim.tick, tick_before, "step after the outcome is a no-op")

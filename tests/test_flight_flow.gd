extends TestCase

var _balance := Balance.load_default()


func _flow(id: String) -> FlightFlow:
	return FlightFlow.new(LevelLoader.load_level(id, _balance).level, _balance)


func test_take_off_starts_the_clock_at_zero() -> void:
	var flow := _flow("lvl_00_calm")
	check_eq(flow.phase, FlightFlow.Phase.BRIEFING, "starts at the briefing")
	var input := SimInput.make(Vector2(600, 300), true)
	check(flow.step(input).is_empty(), "no events during the briefing")
	check_eq(flow.sim.tick, 0, "the briefing does not step the sim")
	flow.take_off()
	check_eq(flow.phase, FlightFlow.Phase.FLYING, "flying after take-off")
	check_eq(flow.sim.time(), 0.0, "clock at zero at take-off")
	flow.step(input)
	check_eq(flow.sim.tick, 1, "one tick after the first step")


func test_step_after_the_outcome_is_a_no_op() -> void:
	var flow := _flow("lvl_00_calm")
	flow.take_off()
	var input := SimInput.make(Vector2(600, 300), false)
	while flow.phase == FlightFlow.Phase.FLYING:
		flow.step(input)
	check_eq(flow.sim.outcome, FlightSim.Outcome.FINISHED, "sim finished")
	check_eq(flow.phase, FlightFlow.Phase.REVEAL, "reveal sequence after the last moment")
	var tick := flow.sim.tick
	var count := flow.sim.smoke.count()
	check(flow.sim.step(SimInput.make(Vector2(600, 300), true)).is_empty(), "sim step is a no-op")
	check(flow.step(SimInput.make(Vector2(600, 300), true)).is_empty(), "flow step is a no-op")
	check_eq(flow.sim.tick, tick, "tick unchanged")
	check_eq(flow.sim.smoke.count(), count, "no smoke after the outcome")


func test_smoke_after_the_first_moment_emits_nothing() -> void:
	var flow := _flow("lvl_00_spike_window")
	flow.take_off()
	var input := SimInput.make(Vector2(400, 300), true)
	var at_first_moment := -1
	while flow.phase == FlightFlow.Phase.FLYING:
		flow.step(input)
		if at_first_moment < 0 and flow.sim.tick >= flow.sim.moment_ticks[0]:
			at_first_moment = flow.sim.smoke.count()
	check(at_first_moment > 0, "smoke was laid before the first moment")
	check_eq(flow.sim.smoke.count(), at_first_moment, "no emission from the first moment on")
	check_eq(flow.sim.moments.size(), 5, "window played to its end")


func test_reveal_sequence_runs_to_the_result() -> void:
	var flow := _flow("lvl_00_calm")
	flow.take_off()
	check_eq(flow.frame_alpha(), 1.0, "frame fully visible in flight")
	while flow.phase == FlightFlow.Phase.FLYING:
		flow.step(SimInput.make(Vector2(600, 300), false))
	check_eq(flow.overlay_alpha(), 0.0, "no overlay during the reveal hold")
	flow.advance(FlightFlow.FRAME_FADE_S)
	check_eq(flow.frame_alpha(), 0.0, "frame faded out after 0.6 s")
	flow.advance(FlightFlow.REVEAL_HOLD_S)
	check_eq(flow.phase, FlightFlow.Phase.RESULT, "result after the hold")
	flow.advance(FlightFlow.OVERLAY_FADE_S * 0.5)
	check_near(flow.overlay_alpha(), 0.5, 1e-6, "overlay fades in over 0.4 s")
	flow.advance(FlightFlow.OVERLAY_FADE_S)
	check_eq(flow.overlay_alpha(), 1.0, "overlay fully visible")


func test_restart_gives_a_fresh_sim() -> void:
	var flow := _flow("lvl_00_calm")
	flow.take_off()
	var old_sim := flow.sim
	for i in 90:
		flow.step(SimInput.make(Vector2(600, 300), true))
	check(flow.sim.smoke.count() > 0, "smoke was laid")
	flow.restart()
	check(flow.sim != old_sim, "new sim object")
	check_eq(flow.sim.tick, 0, "t = 0")
	check_eq(flow.sim.smoke.count(), 0, "no particles")
	check_eq(flow.phase, FlightFlow.Phase.FLYING, "restart flies at once")
	check_eq(flow.frame_alpha(), 1.0, "frame restored")


func test_hud_fades_in_the_last_three_seconds() -> void:
	var flow := _flow("lvl_00_calm")
	flow.take_off()
	check_eq(flow.hud_alpha(), 1.0, "full alpha far from the reveal")
	while flow.seconds_to_next_moment() > 1.5:
		flow.step(SimInput.make(Vector2(600, 300), false))
	check_near(flow.hud_alpha(), lerpf(1.0, FlightFlow.HUD_MIN_ALPHA, 0.5), 0.02, "half faded at 1.5 s")


func test_stars_follow_the_thresholds() -> void:
	var level := LevelLoader.load_level("lvl_00_calm", _balance).level
	var thresholds := _balance.star_thresholds
	check_eq(level.stars.size(), 0, "calm uses the global thresholds")
	var expected := {0.449: 0, 0.45: 1, 0.65: 2, 0.80: 3}
	for score: float in expected:
		var report := Legibility.MomentReport.new()
		report.score = score
		var moments: Array[Legibility.MomentReport] = [report]
		check_eq(Legibility.summarise(moments, thresholds).stars, expected[score], "stars at %s" % score)

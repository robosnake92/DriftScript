extends TestCase

var _balance := Balance.load_default()


func test_window_result_is_the_mean_of_moments() -> void:
	var level := LevelLoader.load_level("lvl_00_spike_window", _balance).level
	var bot := BotRunner.make_bot("solver", level, _balance)
	var sim := FlightSim.new(level, _balance)
	var reveals := 0
	while sim.outcome == FlightSim.Outcome.RUNNING:
		for e in sim.step(bot.input_for(sim)):
			if e.kind == SimEvent.Kind.REVEAL_MOMENT:
				reveals += 1
	check_eq(reveals, 5, "one event per moment")
	check_eq(sim.result.moments.size(), 5, "five moment reports")
	check_eq(sim.moment_positions.size(), 5, "five snapshots")
	var sum := 0.0
	for m in sim.result.moments:
		sum += m.score
	check_near(sim.result.legibility, sum / 5.0, 1e-9, "legibility is the mean")
	check_vec_near(sim.result.moments[0].slot_offset[0], Vector2.ZERO, 1e-9, "no offset at the first moment")
	check(sim.result.moments[4].slot_offset[0].x > 10.0, "frame drifts with the wind")


func test_no_smoke_scores_zero() -> void:
	var level := LevelLoader.load_level("lvl_00_calm", _balance).level
	var sim := FlightSim.new(level, _balance)
	while sim.outcome == FlightSim.Outcome.RUNNING:
		sim.step(SimInput.make(level.start, false))
	check_eq(sim.result.legibility, 0.0, "legibility")
	check_eq(sim.result.stars, 0, "stars")

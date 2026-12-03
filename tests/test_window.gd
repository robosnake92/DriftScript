extends TestCase

var _balance := Balance.load_default()


func test_moments_are_five_sorted_and_spaced() -> void:
	var level := LevelLoader.load_level("lvl_00_spike_window", _balance).level
	var ticks := Reveal.moment_ticks(level, _balance)
	check_eq(ticks.size(), 5, "five moments")
	check_eq(ticks[0], roundi(level.reveal * _balance.sim_hz), "first moment is T")
	check_eq(ticks[4], roundi((level.reveal + level.window) * _balance.sim_hz), "last moment is T + W")
	var gap := ceili(_balance.moment_min_gap * _balance.sim_hz)
	for i in range(1, 5):
		check(ticks[i] - ticks[i - 1] >= gap, "moments %d and %d are at least 0.5 s apart" % [i - 1, i])


func test_moments_repeat_for_the_same_seed() -> void:
	var level := LevelLoader.load_level("lvl_00_spike_window", _balance).level
	check_eq(Reveal.moment_ticks(level, _balance), Reveal.moment_ticks(level, _balance), "same seed, same moments")
	level.seed_value += 1
	var other := Reveal.moment_ticks(level, _balance)
	check(other != Reveal.moment_ticks(LevelLoader.load_level("lvl_00_spike_window", _balance).level, _balance),
		"another seed moves the middle moments")


func test_single_reveal_has_one_moment() -> void:
	var level := LevelLoader.load_level("lvl_00_calm", _balance).level
	check_eq(Reveal.moment_ticks(level, _balance).size(), 1, "one moment")


func test_legibility_is_the_mean_of_moment_scores() -> void:
	var level := LevelLoader.load_level("lvl_00_spike_window", _balance).level
	var bot := BotRunner.make_bot("solver", level, _balance)
	var sim := FlightSim.new(level, _balance)
	while sim.outcome == FlightSim.Outcome.RUNNING:
		sim.step(bot.input_for(sim))
	var sum := 0.0
	for report in sim.result.moments:
		sum += report.score
	check_eq(sim.result.moments.size(), 5, "five reports")
	check_near(sim.result.legibility, sum / 5.0, 1e-9, "mean of the moments")


func test_the_frame_drift_arrows_match_the_last_moment_offsets() -> void:
	var level := LevelLoader.load_level("lvl_00_spike_window", _balance).level
	var sim := FlightSim.new(level, _balance)
	var drift := Legibility.slot_offsets(sim.layout, sim.wind, sim.first_moment_time(), sim.end_time(), _balance)
	check_eq(drift.size(), sim.layout.slots.size(), "one arrow per slot")
	check(drift[0].x > 10.0, "the slots drift east with the wind")

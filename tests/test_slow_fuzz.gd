extends TestCase

const SEEDS := [1, 2, 3]

var _balance := Balance.load_default()


func _level_ids() -> PackedStringArray:
	return Progress.default_order()


func test_random_bot_finishes_every_level() -> void:
	for id in _level_ids():
		var level := LevelLoader.load_level(id, _balance).level
		for seed_value: int in SEEDS:
			var bot := BotRunner.make_bot("random", level, _balance, seed_value)
			var sim := FlightSim.new(level, _balance)
			var finite := true
			var peak := 0
			while sim.outcome == FlightSim.Outcome.RUNNING:
				sim.step(bot.input_for(sim))
				peak = maxi(peak, sim.smoke.count())
				finite = finite and is_finite(sim.plane.pos.x) and is_finite(sim.plane.pos.y)
			for p in sim.smoke.positions:
				finite = finite and is_finite(p.x) and is_finite(p.y)
			var label := "%s seed %d" % [id, seed_value]
			check_eq(sim.outcome, FlightSim.Outcome.FINISHED, "%s finishes" % label)
			check(finite, "%s has no NaN positions" % label)
			check(peak <= _balance.max_particles, "%s particle count %d" % [label, peak])
			check(sim.result != null and is_finite(sim.result.legibility), "%s has a result" % label)

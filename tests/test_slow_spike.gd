extends TestCase

const FIXTURES := [
	"lvl_00_spike_steady", "lvl_00_spike_shear", "lvl_00_spike_thermal",
	"lvl_00_spike_gust", "lvl_00_spike_window",
]

var _balance := Balance.load_default()


func test_bots_on_the_spike_fixtures() -> void:
	for id: String in FIXTURES:
		var solver := BotRunner.run(id, "solver", _balance)
		var again := BotRunner.run(id, "solver", _balance)
		var null_run := BotRunner.run(id, "null", _balance)
		var naive := BotRunner.run(id, "naive", _balance)
		var sloppy := BotRunner.run(id, "sloppy", _balance)
		var heuristic := BotRunner.run(id, "heuristic", _balance)
		print("  %s solver %.2f heuristic %.2f sloppy %.2f naive %.2f null %.2f" % [
			id, solver["legibility"], heuristic["legibility"], sloppy["legibility"],
			naive["legibility"], null_run["legibility"]])
		check(solver["legibility"] >= _balance.solver_min_score, "%s solver %.3f" % [id, solver["legibility"]])
		check_eq(solver["legibility"], again["legibility"], "%s solver is deterministic" % id)
		check_eq(null_run["legibility"], 0.0, "%s null" % id)
		check(naive["legibility"] < 0.45, "%s naive %.3f" % [id, naive["legibility"]])
		check(sloppy["legibility"] >= 0.45, "%s sloppy %.3f" % [id, sloppy["legibility"]])
		if id != "lvl_00_spike_thermal":
			check(heuristic["legibility"] >= 0.45, "%s heuristic %.3f" % [id, heuristic["legibility"]])
		check(not solver["late"], "%s plan is not late" % id)
		check(not solver["plan_out_of_airspace"], "%s plan stays in the airspace" % id)
		check(not solver["plane_out_of_airspace"], "%s plane stays in the airspace" % id)

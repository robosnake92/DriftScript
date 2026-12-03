extends TestCase

var _balance := Balance.load_default()


func _authored_ids() -> PackedStringArray:
	var json := JSON.new()
	json.parse(FileAccess.get_file_as_string("res://data/level_order.json"))
	var out := PackedStringArray()
	for id: String in json.data:
		if FileAccess.file_exists(LevelLoader.LEVEL_DIR + id + ".json"):
			out.append(id)
	return out


func test_must_rules_for_every_authored_level() -> void:
	for id in _authored_ids():
		var level := LevelLoader.load_level(id, _balance).level
		var number := int(level.level_number())
		var solver := BotRunner.run(id, "solver", _balance)
		var null_run := BotRunner.run(id, "null", _balance)
		var naive := BotRunner.run(id, "naive", _balance)
		var sloppy := BotRunner.run(id, "sloppy", _balance)
		var heuristic := BotRunner.run(id, "heuristic", _balance)
		print("  %s solver %.2f heuristic %.2f sloppy %.2f naive %.2f null %.2f" % [
			id, solver["legibility"], heuristic["legibility"], sloppy["legibility"],
			naive["legibility"], null_run["legibility"]])
		check(solver["legibility"] >= _balance.solver_min_score, "%s solver %.3f" % [id, solver["legibility"]])
		check_eq(null_run["legibility"], 0.0, "%s null" % id)
		check(not null_run["passed"], "%s null fails" % id)
		if number >= 4:
			check(naive["legibility"] < 0.45, "%s naive %.3f" % [id, naive["legibility"]])
		check(sloppy["legibility"] >= 0.45, "%s sloppy %.3f" % [id, sloppy["legibility"]])
		if level.first_order:
			check(heuristic["legibility"] >= 0.45, "%s heuristic %.3f" % [id, heuristic["legibility"]])
		check(not solver["late"], "%s solver finishes writing in time" % id)
		check(not solver["plan_out_of_airspace"], "%s plan stays in the airspace" % id)
		check(not solver["plane_out_of_airspace"], "%s plane stays in the airspace" % id)

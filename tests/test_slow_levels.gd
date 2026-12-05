extends TestCase

var _balance := Balance.load_default()


func _level_ids() -> PackedStringArray:
	var json := JSON.new()
	json.parse(FileAccess.get_file_as_string("res://data/level_order.json"))
	var out := PackedStringArray()
	for id: String in json.data:
		out.append(id)
	return out


func test_must_rules_for_every_authored_level() -> void:
	_check_must_rules("print")


func test_must_rules_in_cursive() -> void:
	Glyphs.style = Glyphs.Style.CURSIVE
	_check_must_rules("cursive")
	Glyphs.style = Glyphs.Style.PRINT


func _check_must_rules(style: String) -> void:
	for id in _level_ids():
		var level := LevelLoader.load_level(id, _balance).level
		var number := int(level.level_number())
		var tag := "%s %s" % [style, id]
		var solver := BotRunner.run(id, "solver", _balance)
		var null_run := BotRunner.run(id, "null", _balance)
		var naive := BotRunner.run(id, "naive", _balance)
		var sloppy := BotRunner.run(id, "sloppy", _balance)
		var heuristic := BotRunner.run(id, "heuristic", _balance)
		print("  %s solver %.2f heuristic %.2f sloppy %.2f naive %.2f null %.2f" % [
			tag, solver["legibility"], heuristic["legibility"], sloppy["legibility"],
			naive["legibility"], null_run["legibility"]])
		check(solver["legibility"] >= _balance.solver_min_score, "%s solver %.3f" % [tag, solver["legibility"]])
		check_eq(null_run["legibility"], 0.0, "%s null" % tag)
		check(not null_run["passed"], "%s null fails" % tag)
		if number >= 4:
			check(naive["legibility"] < 0.45, "%s naive %.3f" % [tag, naive["legibility"]])
		check(sloppy["legibility"] >= 0.45, "%s sloppy %.3f" % [tag, sloppy["legibility"]])
		if level.first_order:
			check(heuristic["legibility"] >= 0.45, "%s heuristic %.3f" % [tag, heuristic["legibility"]])
		check(not solver["late"], "%s solver finishes writing in time" % tag)
		check(not solver["plan_out_of_airspace"], "%s plan stays in the airspace" % tag)
		check(not solver["plane_out_of_airspace"], "%s plane stays in the airspace" % tag)

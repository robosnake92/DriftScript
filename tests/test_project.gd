extends TestCase


func test_input_actions_exist() -> void:
	for action in ["smoke", "lens", "undo", "restart", "pause", "moment_prev", "moment_next"]:
		check(InputMap.has_action(action), "action %s" % action)
	check_eq(InputMap.action_get_events("smoke").size(), 2, "smoke has mouse and key")
	check_eq(InputMap.action_get_events("moment_prev").size(), 2, "moment_prev has arrow and A")


func test_physics_rate() -> void:
	check_eq(int(ProjectSettings.get_setting("physics/common/physics_ticks_per_second")), 30, "tick rate")


func test_balance_defaults_match_resource() -> void:
	var from_file := Balance.load_default()
	var fresh := Balance.new()
	for prop in fresh.get_property_list():
		if prop["usage"] & PROPERTY_USAGE_STORAGE and prop["name"] != "script":
			check_eq(from_file.get(prop["name"]), fresh.get(prop["name"]), "balance.%s" % prop["name"])


func test_every_script_compiles() -> void:
	var stack: Array[String] = ["res://scripts", "res://tests"]
	var count := 0
	while not stack.is_empty():
		var dir: String = stack.pop_back()
		for sub in DirAccess.get_directories_at(dir):
			stack.append(dir.path_join(sub))
		for file in DirAccess.get_files_at(dir):
			if file.ends_with(".gd"):
				var script := load(dir.path_join(file)) as GDScript
				check(script != null and script.can_instantiate(), "%s/%s compiles" % [dir, file])
				count += 1
	check(count > 20, "scripts were found")

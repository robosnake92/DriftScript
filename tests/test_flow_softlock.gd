extends TestCase

const QUIT_TEXT := "Quit"


func test_every_reachable_progress_state_has_something_to_play() -> void:
	for passed in 16:
		var p := Progress.new(Progress.default_order())
		for i in passed:
			p.record(p.order[i], 1)
		if passed == 15:
			check(p.game_complete(), "15 passed is complete")
			check_eq(p.continue_level(), "", "no level to continue when complete")
			continue
		var next := p.continue_level()
		check(next != "" and p.is_unlocked(next), "state %d has a playable level" % passed)
		check_eq(next, p.order[passed], "state %d continues at the first unpassed level" % passed)


func test_every_screen_leads_back_to_the_title() -> void:
	var saved_progress := GameFlow.progress
	GameFlow.dry_run = true
	GameFlow.progress = Progress.new(Progress.default_order())
	GameFlow.progress.record(GameFlow.progress.order[0], 1)
	GameFlow.level_id = GameFlow.progress.order[0]
	var root := (Engine.get_main_loop() as SceneTree).root
	var edges := {}

	edges["title"] = _presses(root, TitleScreen.new())
	edges["select"] = _presses(root, LevelSelect.new())
	edges["end"] = _presses(root, EndScreen.new())
	edges["settings"] = _settings_edges(root)
	_flight_edges(root, edges)

	GameFlow.progress = saved_progress
	GameFlow.dry_run = false
	for screen: String in ["title", "select", "briefing", "pause", "settings", "result", "end"]:
		check(edges.has(screen), "%s was exercised" % screen)
		check(_reaches_title(edges, screen), "%s leads back to the title" % screen)


func _flight_edges(root: Window, edges: Dictionary) -> void:
	var scene := load("res://scenes/flight.tscn").instantiate() as FlightScene
	root.add_child(scene)
	edges["briefing"] = _press_visible(scene)
	edges["briefing"].append("pause")
	scene._take_off()
	scene._open_pause()
	edges["pause"] = _press_visible(scene)
	edges["pause"].append("settings")
	scene._resume()
	var bot := NullBot.new(scene.flow.level.start)
	while scene.flow.phase == FlightFlow.Phase.FLYING:
		scene._step(bot.input_for(scene.flow.sim))
	scene.flow.skip_to_result()
	scene._process(0.0)
	edges["result"] = _press_visible(scene)
	scene.queue_free()


func _settings_edges(root: Window) -> Array:
	var menu := SettingsMenu.new()
	root.add_child(menu)
	menu.open()
	var closed := [false]
	menu.closed.connect(func() -> void: closed[0] = true)
	var back_pressed := false
	for button in _visible_buttons(menu):
		if button.text == Strings.BACK:
			button.pressed.emit()
			back_pressed = true
	check(back_pressed and closed[0], "settings has a Back button that closes it")
	menu.queue_free()
	return ["title"]


func _presses(root: Window, node: Control) -> Array:
	root.add_child(node)
	var out := _press_visible(node)
	node.queue_free()
	return out


# Presses every visible button once and returns the screens the presses navigated to.
func _press_visible(node: Node) -> Array:
	var out := []
	for button in _visible_buttons(node):
		if button.text == QUIT_TEXT:
			continue
		GameFlow.navigation_log.clear()
		button.pressed.emit()
		for screen in GameFlow.navigation_log:
			out.append(_screen_name(screen))
	return out


func _visible_buttons(node: Node) -> Array[BaseButton]:
	var out: Array[BaseButton] = []
	if node is BaseButton and (node as Control).is_visible_in_tree():
		out.append(node)
	for child in node.get_children():
		out.append_array(_visible_buttons(child))
	return out


func _screen_name(screen: GameFlow.Screen) -> String:
	match screen:
		GameFlow.Screen.TITLE:
			return "title"
		GameFlow.Screen.SELECT:
			return "select"
		GameFlow.Screen.END:
			return "end"
	return "briefing"


func _reaches_title(edges: Dictionary, from: String) -> bool:
	var seen := {from: true}
	var queue := [from]
	while not queue.is_empty():
		var current: String = queue.pop_front()
		if current == "title":
			return true
		for next: String in edges.get(current, []):
			if not seen.has(next):
				seen[next] = true
				queue.append(next)
	return false

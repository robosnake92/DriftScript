extends TestCase

const PATH := "user://test_progress.cfg"


func _fresh() -> Progress:
	return Progress.new(Progress.default_order())


func test_fresh_state_unlocks_only_level_one() -> void:
	var p := _fresh()
	check_eq(p.order.size(), 15, "level count")
	check(p.is_unlocked(p.order[0]), "level 1 is unlocked")
	for i in range(1, 15):
		check(not p.is_unlocked(p.order[i]), "%s is locked" % p.order[i])
	check(not p.game_complete(), "not complete")
	check(not p.started(), "not started")
	check_eq(p.continue_level(), p.order[0], "continue points at level 1")


func test_zero_stars_unlock_nothing_and_one_star_unlocks_the_next() -> void:
	var p := _fresh()
	p.record(p.order[0], 0)
	check(not p.is_unlocked(p.order[1]), "0 stars unlock nothing")
	p.record(p.order[0], 1)
	check(p.is_unlocked(p.order[1]), "1 star unlocks the next")
	check(not p.is_unlocked(p.order[2]), "only the next")
	check_eq(p.next_level(p.order[0]), p.order[1], "next level")
	check_eq(p.next_level(p.order[14]), "", "nothing after the last level")


func test_best_stars_never_decrease() -> void:
	var p := _fresh()
	p.record(p.order[0], 3)
	p.record(p.order[0], 1)
	p.record(p.order[0], 0)
	check_eq(p.stars(p.order[0]), 3, "best kept")
	p.record("lvl_00_calm", 3)
	check(not p.best_stars.has("lvl_00_calm"), "ids outside the order are ignored")
	p.record(p.order[1], 9)
	check_eq(p.stars(p.order[1]), 3, "stars are clamped to 3")


func test_best_score_keeps_the_highest_attempt() -> void:
	var p := _fresh()
	var id := p.order[0]
	check(not p.has_score(id), "no score before an attempt")
	p.record(id, 0, 0.31)
	check(p.has_score(id), "a failed attempt still records its score")
	p.record(id, 2, 0.72)
	p.record(id, 1, 0.5)
	check_near(p.score(id), 0.72, 1e-6, "best score kept")
	p.record(id, 3)
	check_near(p.score(id), 0.72, 1e-6, "a record without a score leaves it alone")
	p.record(id, 3, 1.4)
	check_near(p.score(id), 1.0, 1e-6, "scores are clamped to 1")


func test_letterings_keep_separate_scores() -> void:
	var p := _fresh()
	var id := p.order[0]
	p.record(id, 3, 0.95)
	p.record(id, 1, 0.6, Glyphs.Style.CURSIVE)
	check_near(p.score(id, Glyphs.Style.PRINT), 0.95, 1e-6, "print best")
	check_near(p.score(id, Glyphs.Style.CURSIVE), 0.6, 1e-6, "cursive best is its own")
	check_eq(p.stars(id), 3, "stars are shared")
	check_eq(p.save(PATH), OK, "save")
	var loaded := _fresh()
	loaded.load_from(PATH)
	check_near(loaded.score(id, Glyphs.Style.CURSIVE), 0.6, 1e-6, "cursive score round trip")
	check_near(loaded.score(id, Glyphs.Style.PRINT), 0.95, 1e-6, "print score round trip")
	check(not loaded.has_score(p.order[1], Glyphs.Style.CURSIVE), "no cursive score invented")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func test_layout_remembers_its_lettering() -> void:
	var balance := Balance.load_default()
	var level := LevelLoader.load_level(Progress.default_order()[0], balance).level
	Glyphs.style = Glyphs.Style.CURSIVE
	var layout := WordLayout.new(level, balance)
	Glyphs.style = Glyphs.Style.PRINT
	check_eq(layout.style, Glyphs.Style.CURSIVE, "a run is scored under the lettering it started with")


func test_scores_round_trip_and_old_files_load() -> void:
	var p := _fresh()
	p.record(p.order[0], 3, 0.934)
	p.record(p.order[1], 0, 0.2)
	check_eq(p.save(PATH), OK, "save")
	var loaded := _fresh()
	loaded.load_from(PATH)
	check_near(loaded.score(p.order[0]), 0.934, 1e-6, "level 1 score")
	check_near(loaded.score(p.order[1]), 0.2, 1e-6, "failed level 2 score")
	check(not loaded.has_score(p.order[2]), "unplayed level has no score")
	var old := ConfigFile.new()
	old.set_value(Progress.SECTION, p.order[0], 2)
	old.save(PATH)
	var legacy := _fresh()
	legacy.load_from(PATH)
	check_eq(legacy.stars(p.order[0]), 2, "stars from a file saved before scores existed")
	check(not legacy.has_score(p.order[0]), "no score invented for an old file")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func test_round_trip_through_a_config_file() -> void:
	var p := _fresh()
	p.record(p.order[0], 3)
	p.record(p.order[1], 2)
	p.record(p.order[2], 1)
	check_eq(p.save(PATH), OK, "save")
	var loaded := _fresh()
	loaded.load_from(PATH)
	check_eq(loaded.stars(p.order[0]), 3, "level 1")
	check_eq(loaded.stars(p.order[1]), 2, "level 2")
	check_eq(loaded.stars(p.order[2]), 1, "level 3")
	check_eq(loaded.stars(p.order[3]), 0, "level 4")
	check_eq(loaded.total_stars(), 6, "total")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	var missing := _fresh()
	missing.load_from(PATH)
	check(not missing.started(), "a missing file loads as a fresh state")


func test_game_complete_needs_every_level_passed() -> void:
	var p := _fresh()
	for i in 14:
		p.record(p.order[i], 3)
	check(not p.game_complete(), "14 levels is not complete")
	p.record(p.order[14], 0)
	check(not p.game_complete(), "level 15 at 0 stars is not complete")
	p.record(p.order[14], 1)
	check(p.game_complete(), "all passed")
	check_eq(p.continue_level(), "", "nothing left to continue")
	check_eq(p.total_stars(), 43, "total stars")

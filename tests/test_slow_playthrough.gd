extends TestCase

var _balance := Balance.load_default()


func test_solver_plays_the_whole_game() -> void:
	var progress := Progress.new(Progress.default_order())
	var run := BotRunner.play_through(progress, "solver", _balance)
	check(run["cleared"], "the solver reaches the end")
	check(progress.game_complete(), "game_complete after the run")
	for id in progress.order:
		check(progress.stars(id) >= 1, "%s passed" % id)
	check(run["seconds"] >= 450.0, "bot time %.0f s clears the play-time gate" % run["seconds"])


func test_null_bot_is_stopped_at_level_one() -> void:
	var progress := Progress.new(Progress.default_order())
	var run := BotRunner.play_through(progress, "null", _balance)
	check(not run["cleared"], "the null bot does not clear the game")
	check_eq(progress.stars(progress.order[0]), 0, "level 1 fails")
	check(not progress.is_unlocked(progress.order[1]), "level 2 stays locked")
	check(not progress.game_complete(), "not complete")

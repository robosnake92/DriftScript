class_name BotRunner extends RefCounted

const BOT_IDS := ["solver", "heuristic", "sloppy", "naive", "null", "random"]


static func make_bot(bot_id: String, level: LevelDef, balance: Balance, seed_value: int = 0) -> Bot:
	match bot_id.trim_prefix("bot_"):
		"solver":
			return SolverBot.new(SolverPlanner.plan(level, balance, SolverPlanner.Mode.EXACT), balance)
		"heuristic":
			return SolverBot.new(
				SolverPlanner.plan(level, balance, SolverPlanner.Mode.FIRST_ORDER), balance)
		"sloppy":
			return SolverBot.new(SolverPlanner.plan(level, balance, SolverPlanner.Mode.EXACT),
				balance, balance.sloppy_delay, balance.sloppy_wobble_px)
		"naive":
			return SolverBot.new(NaiveBot.plan(level, balance), balance)
		"null":
			return NullBot.new(level.start)
		"random":
			return RandomBot.new(seed_value, balance, level.start)
	return null


static func run(level_id: String, bot_id: String, balance: Balance = null, seed_value: int = 0) -> Dictionary:
	if balance == null:
		balance = Balance.load_default()
	var loaded := LevelLoader.load_level(level_id, balance)
	if not loaded.ok():
		return {"level": level_id, "bot": bot_id, "error": "; ".join(loaded.errors)}
	return run_level(loaded.level, bot_id, balance, seed_value)


static func run_level(level: LevelDef, bot_id: String, balance: Balance, seed_value: int = 0) -> Dictionary:
	var bot := make_bot(bot_id, level, balance, seed_value)
	var sim := FlightSim.new(level, balance)
	var area := balance.airspace
	var plane_out := false
	var max_particles := 0
	while sim.outcome == FlightSim.Outcome.RUNNING:
		sim.step(bot.input_for(sim))
		max_particles = maxi(max_particles, sim.smoke.count())
		var p := sim.plane.pos
		if is_nan(p.x) or is_nan(p.y) or p.x <= area.position.x or p.x >= area.end.x \
				or p.y <= area.position.y or p.y >= area.end.y:
			plane_out = true
	var result := sim.result
	var planned_out := bot is SolverBot and (bot as SolverBot).plan_out_of_airspace()
	return {
		"level": level.id,
		"bot": bot_id.trim_prefix("bot_"),
		"legibility": result.legibility,
		"stars": result.stars,
		"passed": result.stars >= 1,
		"seconds": sim.time(),
		"late": bot.plan_late(),
		"plan_out_of_airspace": planned_out,
		"plane_out_of_airspace": plane_out,
		"max_particles": max_particles,
		"moment_scores": result.moments.map(func(m: Legibility.MomentReport) -> float: return m.score),
	}


# Plays the levels in order through `progress`, retrying a failed level up to `max_attempts`
# times. Returns the sim seconds spent and whether every level ended passed.
static func play_through(progress: Progress, bot_id: String, balance: Balance, max_attempts: int = 3) -> Dictionary:
	var seconds := 0.0
	var id: String = progress.order[0] if not progress.order.is_empty() else ""
	while id != "":
		var passed := false
		for _attempt in max_attempts:
			var result := run(id, bot_id, balance)
			if result.has("error"):
				break
			seconds += float(result["seconds"])
			progress.record(id, int(result["stars"]), float(result["legibility"]), Glyphs.style)
			if result["passed"]:
				passed = true
				break
		if not passed:
			break
		id = progress.next_level(id)
	return {"seconds": seconds, "cleared": progress.game_complete()}

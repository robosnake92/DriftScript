extends TestCase

var _balance := Balance.load_default()


func _run(bot_id: String) -> FlightSim:
	var level := LevelLoader.load_level("lvl_00_spike_steady", _balance).level
	var bot := BotRunner.make_bot(bot_id, level, _balance)
	var sim := FlightSim.new(level, _balance)
	while sim.outcome == FlightSim.Outcome.RUNNING:
		sim.step(bot.input_for(sim))
	return sim


func _expect_sets_match_report(sim: FlightSim, label: String) -> void:
	var report := sim.result.moments[0]
	var draw_set := ScoreOverlay.build(report)
	var covered := PackedVector2Array()
	var gaps := PackedVector2Array()
	var on_letter := PackedInt32Array()
	var stray := PackedInt32Array()
	for letter in report.letters:
		for k in letter.samples.size():
			(covered if letter.covered[k] == 1 else gaps).append(letter.samples[k])
		for k in letter.region_particles.size():
			(on_letter if letter.on_letter[k] == 1 else stray).append(letter.region_particles[k])
	check_eq(draw_set.covered, covered, "%s: green samples" % label)
	check_eq(draw_set.gaps, gaps, "%s: red samples" % label)
	check_eq(draw_set.on_letter, on_letter, "%s: on-letter smoke" % label)
	check_eq(draw_set.stray, stray, "%s: coral smoke" % label)
	check_eq(draw_set.outside, report.outside, "%s: dimmed smoke" % label)

	var particle_count := sim.moment_positions[0].size()
	check_eq(draw_set.on_letter.size() + draw_set.stray.size() + draw_set.outside.size(),
		particle_count, "%s: every particle drawn exactly once" % label)
	var tints := draw_set.tints(particle_count)
	var stray_tints := 0
	var outside_tints := 0
	for tint in tints:
		stray_tints += 1 if tint == SmokeView.Tint.STRAY else 0
		outside_tints += 1 if tint == SmokeView.Tint.OUTSIDE else 0
	check_eq(stray_tints, stray.size(), "%s: coral tints" % label)
	check_eq(outside_tints, report.outside.size(), "%s: dimmed tints" % label)
	var sample_total := 0
	for letter in report.letters:
		sample_total += letter.samples.size()
	check_eq(covered.size() + gaps.size(), sample_total, "%s: every sample drawn" % label)


func test_solver_overlay_matches_report() -> void:
	var sim := _run("solver")
	_expect_sets_match_report(sim, "solver")
	var draw_set := ScoreOverlay.build(sim.result.moments[0])
	check(draw_set.covered.size() > 4 * draw_set.gaps.size(), "solver samples are mostly green")


func test_naive_overlay_matches_report() -> void:
	var sim := _run("naive")
	_expect_sets_match_report(sim, "naive")
	var draw_set := ScoreOverlay.build(sim.result.moments[0])
	check(draw_set.gaps.size() > 2 * draw_set.covered.size(), "naive samples are mostly red")
	check(draw_set.stray.size() + draw_set.outside.size() > 0, "naive smoke is stray or outside")

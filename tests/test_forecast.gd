extends TestCase


func test_forecast_matches_the_smoke() -> void:
	var balance := Balance.load_default()
	var level := LevelLoader.load_level("lvl_00_mixed", balance).level
	var sim := FlightSim.new(level, balance)
	var origins := PackedVector2Array()
	while sim.outcome == FlightSim.Outcome.RUNNING:
		var t := sim.time()
		var cursor := Vector2(640 + 400 * sin(t * 0.7), 300 + 200 * cos(t * 0.5))
		sim.step(SimInput.make(cursor, t < 20.0))
		if sim.smoke.count() > origins.size():
			origins.append(sim.smoke.positions[sim.smoke.count() - 1])
	var wind := WindField.new(level.wind, balance)
	var worst := 0.0
	var checked := 0
	for k in 50:
		var i := k * (origins.size() - 1) / 49
		var predicted := Forecast.point(wind, origins[i], sim.smoke.emit_times[i],
			sim.first_moment_time(), balance.forecast_dt)
		worst = maxf(worst, predicted.distance_to(sim.smoke.positions[i]))
		checked += 1
	check_eq(checked, 50, "fifty emission points")
	check(worst <= 2.0, "worst forecast error %.3f px" % worst)

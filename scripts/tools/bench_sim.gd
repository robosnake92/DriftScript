extends SceneTree

const PARTICLES := 2760
const TICKS := 90


func _initialize() -> void:
	var balance := Balance.load_default()
	var level := LevelLoader.load_level("lvl_00_mixed", balance).level
	var field := WindField.new(level.wind, balance)
	var smoke := SmokeField.new(balance.max_particles)
	for i in PARTICLES:
		smoke.emit(Vector2(20.0 + fmod(i * 7.3, 1200.0), 60.0 + fmod(i * 3.1, 480.0)), 0.0)
	var dt := 1.0 / balance.sim_hz
	var started := Time.get_ticks_usec()
	for k in TICKS:
		smoke.advect(field, 9.0 + k * dt, dt)
	var per_tick_ms := (Time.get_ticks_usec() - started) / 1000.0 / TICKS
	print("advection, %d particles on %s: %.2f ms per tick" % [PARTICLES, level.id, per_tick_ms])
	for id in ["lvl_00_spike_steady", "lvl_00_spike_shear", "lvl_00_spike_thermal",
			"lvl_00_spike_gust", "lvl_00_spike_window"]:
		var spike := LevelLoader.load_level(id, balance).level
		var planned := Time.get_ticks_msec()
		SolverPlanner.plan(spike, balance, SolverPlanner.Mode.EXACT)
		print("solver planning, %s: %.2f s" % [id, (Time.get_ticks_msec() - planned) / 1000.0])
	quit()

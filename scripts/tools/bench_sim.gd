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
	quit()

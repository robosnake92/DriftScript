extends SceneTree

# Renders one reveal moment of a bot run to a PNG on the CPU (no window needed):
#   godot --headless --audio-driver Dummy -s scripts/tools/score_sheet.gd -- \
#     --level lvl_00_spike_steady --bot solver --out .orch/shots/p1_steady_solver.png [--moment N]
# Green dots are covered samples, red dots are gaps, white discs are on-letter smoke, coral
# discs are stray smoke and dimmed discs lie outside every region.

const SMOKE := Color("FFF8EE")
const STRAY := Color("F26B5B")
const COVERED := Color("2FBF5B")
const GAP := Color("E03131")
const OUTLINE := Color(0.1, 0.15, 0.3, 0.55)


func _initialize() -> void:
	var args := CliArgs.current()
	var balance := Balance.load_default()
	var loaded := LevelLoader.load_level(str(args.get("level", "lvl_00_spike_steady")), balance)
	if not loaded.ok():
		push_error("; ".join(loaded.errors))
		quit(1)
		return
	var level := loaded.level
	var bot := BotRunner.make_bot(str(args.get("bot", "solver")), level, balance)
	var sim := FlightSim.new(level, balance)
	while sim.outcome == FlightSim.Outcome.RUNNING:
		sim.step(bot.input_for(sim))
	var moment := int(args.get("moment", sim.result.worst_moment()))
	var report := sim.result.moments[moment]
	var image := _render(sim, report, sim.moment_positions[moment])
	var path := str(args.get("out", ".orch/shots/score_sheet.png"))
	if path.is_relative_path():
		path = ProjectSettings.globalize_path("res://").path_join(path)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var err := image.save_png(path)
	print("%s %s moment %d/%d score %.2f legibility %.2f %d stars -> %s (%s)" % [
		level.id, args.get("bot", "solver"), moment + 1, sim.result.moments.size(), report.score,
		sim.result.legibility, sim.result.stars, path, error_string(err)])
	quit(0 if err == OK else 1)


func _render(sim: FlightSim, report: Legibility.MomentReport, positions: PackedVector2Array) -> Image:
	var image := Image.create(1280, 720, false, Image.FORMAT_RGBA8)
	image.fill(Color(Skies.colors(sim.level.sky)[1]))
	for letter in report.letters:
		_box(image, letter.slot_box)
	for i in report.outside:
		_disc(image, positions[i], _radius(sim, i, report.t), SMOKE, 0.18)
	for letter in report.letters:
		for k in letter.region_particles.size():
			var i := letter.region_particles[k]
			var color := SMOKE if letter.on_letter[k] == 1 else STRAY
			_disc(image, positions[i], _radius(sim, i, report.t), color, 0.4)
	for letter in report.letters:
		for k in letter.samples.size():
			_disc(image, letter.samples[k], 2.5, COVERED if letter.covered[k] == 1 else GAP, 1.0)
	return image


func _radius(sim: FlightSim, i: int, t: float) -> float:
	return sim.balance.smoke_r0 + sim.balance.smoke_growth * (t - sim.smoke.emit_times[i])


func _box(image: Image, box: Rect2) -> void:
	for x in range(int(box.position.x), int(box.end.x) + 1):
		_blend(image, x, int(box.position.y), OUTLINE, 1.0)
		_blend(image, x, int(box.end.y), OUTLINE, 1.0)
	for y in range(int(box.position.y), int(box.end.y) + 1):
		_blend(image, int(box.position.x), y, OUTLINE, 1.0)
		_blend(image, int(box.end.x), y, OUTLINE, 1.0)


func _disc(image: Image, centre: Vector2, radius: float, color: Color, alpha: float) -> void:
	var r := ceili(radius)
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if dx * dx + dy * dy <= radius * radius:
				_blend(image, int(centre.x) + dx, int(centre.y) + dy, color, alpha)


func _blend(image: Image, x: int, y: int, color: Color, alpha: float) -> void:
	if x < 0 or y < 0 or x >= image.get_width() or y >= image.get_height():
		return
	image.set_pixel(x, y, image.get_pixel(x, y).lerp(color, alpha))

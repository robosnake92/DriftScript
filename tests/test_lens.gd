extends TestCase

var _balance := Balance.load_default()


func _sim(id: String) -> FlightSim:
	return FlightSim.new(LevelLoader.load_level(id, _balance).level, _balance)


func _held() -> SimInput:
	var input := SimInput.make(Vector2(600, 300))
	input.lens = true
	return input


func test_a_four_second_budget_drains_in_120_ticks() -> void:
	var sim := _sim("lvl_00_mixed")
	check_eq(sim.lens_total_ticks, 120, "4 s at 30 Hz")
	for i in 119:
		sim.step(_held())
	check(sim.lens_active, "still active on tick 119")
	check_eq(sim.lens_ticks_left, 1, "one tick left")
	sim.step(_held())
	check_eq(sim.lens_ticks_left, 0, "empty after 120 ticks")
	sim.step(_held())
	check(not sim.lens_active, "lens off once empty")
	check_eq(sim.lens_ticks_left, 0, "budget stays at zero")


func test_budget_only_drains_while_held() -> void:
	var sim := _sim("lvl_00_mixed")
	for i in 30:
		sim.step(SimInput.make(Vector2(600, 300)))
	check_eq(sim.lens_ticks_left, 120, "no drain while released")
	for i in 15:
		sim.step(_held())
	check_near(sim.lens_fraction(), 105.0 / 120.0, 1e-9, "fraction after half a second")


func test_undo_does_not_refund_the_lens() -> void:
	var sim := _sim("lvl_00_mixed")
	sim.step(SimInput.make(Vector2(600, 300), true))
	for i in 30:
		var input := _held()
		input.smoke = true
		sim.step(input)
	var left := sim.lens_ticks_left
	var undo := SimInput.make(Vector2(600, 300))
	undo.undo = true
	sim.step(undo)
	check_eq(sim.lens_ticks_left, left, "undo leaves the budget as it was")
	check_eq(sim.smoke.count(), 0, "the stroke was rewound")


func test_restart_refills_the_lens() -> void:
	var level := LevelLoader.load_level("lvl_00_mixed", _balance).level
	var flow := FlightFlow.new(level, _balance)
	flow.take_off()
	for i in 60:
		flow.step(_held())
	check(flow.sim.lens_ticks_left < 120, "budget used")
	flow.restart()
	check_eq(flow.sim.lens_ticks_left, 120, "restart gives the full budget")


func test_full_mode_never_drains() -> void:
	var sim := _sim("lvl_00_calm")
	check_eq(sim.lens_total_ticks, 0, "full levels have no budget")
	for i in 200:
		sim.step(_held())
	check(not sim.lens_active, "the held input does nothing on a full level")
	check_eq(sim.lens_fraction(), 0.0, "no fraction to show")

extends TestCase

var _balance := Balance.load_default()


func _sim() -> FlightSim:
	return FlightSim.new(LevelLoader.load_level("lvl_00_mixed", _balance).level, _balance)


func _fly(sim: FlightSim, cursor: Vector2, smoke: bool, ticks: int) -> void:
	for i in ticks:
		sim.step(SimInput.make(cursor, smoke))


func _undo(sim: FlightSim) -> Array[SimEvent]:
	var input := SimInput.make(Vector2(600, 300))
	input.undo = true
	return sim.step(input)


func test_undo_restores_the_state_before_the_last_stroke() -> void:
	var sim := _sim()
	_fly(sim, Vector2(400, 300), true, 30)
	_fly(sim, Vector2(400, 200), false, 20)
	var tick := sim.tick
	var pos := sim.plane.pos
	var heading := sim.plane.heading
	var positions := sim.smoke.positions.duplicate()
	var times := sim.smoke.emit_times.duplicate()
	_fly(sim, Vector2(500, 250), true, 25)
	check(sim.smoke.count() > positions.size(), "stroke B laid smoke")
	var events := _undo(sim)
	check_eq(events.size(), 1, "one event")
	check_eq(events[0].kind, SimEvent.Kind.UNDO, "undo event")
	check_eq(sim.tick, tick, "tick rewound to the stroke start")
	check_vec_near(sim.plane.pos, pos, 1e-6, "plane position")
	check_near(sim.plane.heading, heading, 1e-9, "plane heading")
	check_eq(sim.smoke.positions, positions, "particle positions")
	check_eq(sim.smoke.emit_times, times, "emit times")


func test_undo_twice_walks_back_to_before_the_first_stroke() -> void:
	var sim := _sim()
	_fly(sim, Vector2(400, 300), false, 10)
	var start_tick := sim.tick
	_fly(sim, Vector2(400, 300), true, 20)
	_fly(sim, Vector2(500, 300), false, 5)
	_fly(sim, Vector2(500, 200), true, 20)
	_undo(sim)
	check(sim.smoke.count() > 0, "stroke A survives the first undo")
	_undo(sim)
	check_eq(sim.tick, start_tick, "back before stroke A")
	check_eq(sim.smoke.count(), 0, "no smoke")
	check_eq(sim.snapshot_count(), 0, "no snapshots left")


func test_undo_with_no_snapshot_is_a_no_op() -> void:
	var sim := _sim()
	_fly(sim, Vector2(400, 300), false, 10)
	var tick := sim.tick
	var events := _undo(sim)
	check(events.is_empty(), "no event")
	check_eq(sim.tick, tick + 1, "the tick advances normally")


func test_undo_after_the_first_moment_is_ignored() -> void:
	var sim := _sim()
	_fly(sim, Vector2(400, 300), true, 30)
	while sim.tick < sim.moment_ticks[0]:
		sim.step(SimInput.make(Vector2(400, 300)))
	var count := sim.smoke.count()
	var tick := sim.tick
	_undo(sim)
	check_eq(sim.smoke.count(), count, "smoke stays")
	check_eq(sim.tick, tick + 1 if sim.outcome == FlightSim.Outcome.RUNNING else tick, "no rewind")


func test_snapshots_cap_at_32() -> void:
	var sim := _sim()
	for i in 40:
		_fly(sim, Vector2(400, 300), true, 2)
		_fly(sim, Vector2(400, 300), false, 1)
	check_eq(sim.snapshot_count(), 32, "oldest snapshots dropped")


func test_replaying_after_undo_matches_a_run_without_the_stroke() -> void:
	var direct := _sim()
	_fly(direct, Vector2(400, 300), true, 20)
	_fly(direct, Vector2(450, 260), false, 30)
	var rewound := _sim()
	_fly(rewound, Vector2(400, 300), true, 20)
	_fly(rewound, Vector2(450, 260), false, 5)
	var mark := rewound.tick
	_fly(rewound, Vector2(450, 260), true, 10)
	_undo(rewound)
	check_eq(rewound.tick, mark, "rewound to the stroke start")
	_fly(rewound, Vector2(450, 260), false, 30 - 5)
	check_eq(rewound.tick, direct.tick, "same tick")
	check_eq(rewound.smoke.positions, direct.smoke.positions, "same smoke as a run that never drew the stroke")

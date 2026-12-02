class_name FlightScene extends Node2D

var sim: FlightSim
var balance: Balance
var frozen := false

var _args := CliArgs.current()
var _sky: SkyView
var _smoke_view: SmokeView
var _plane_view: PlaneView
var _prev_pos := Vector2.ZERO
var _prev_heading := 0.0


func _ready() -> void:
	balance = GameFlow.balance
	var loaded := LevelLoader.load_level(GameFlow.level_id, balance)
	if not loaded.ok():
		push_error("level %s: %s" % [GameFlow.level_id, "; ".join(loaded.errors)])
		return
	_sky = SkyView.new()
	add_child(_sky)
	_smoke_view = SmokeView.new()
	add_child(_smoke_view)
	_smoke_view.setup(balance.max_particles)
	_plane_view = PlaneView.new()
	add_child(_plane_view)
	_sky.setup(loaded.level.sky)
	_begin(loaded.level)
	if _args.has("at"):
		_fast_forward(float(_args["at"]))


func _begin(level: LevelDef) -> void:
	sim = FlightSim.new(level, balance)
	_prev_pos = sim.plane.pos
	_prev_heading = sim.plane.heading
	frozen = false


func _fast_forward(seconds: float) -> void:
	while sim.time() < seconds and sim.outcome == FlightSim.Outcome.RUNNING:
		_remember_pose()
		sim.step(_scripted_input(sim.time()))
	frozen = true


func _physics_process(_delta: float) -> void:
	if sim == null or frozen:
		return
	if Input.is_action_just_pressed("restart"):
		_begin(sim.level)
		return
	var input := SimInput.make(get_global_mouse_position(), Input.is_action_pressed("smoke"))
	_remember_pose()
	sim.step(input)


func _process(_delta: float) -> void:
	if sim == null:
		return
	var alpha := 1.0 if frozen else Engine.get_physics_interpolation_fraction()
	var pos := _prev_pos.lerp(sim.plane.pos, alpha)
	var heading := _prev_heading + angle_difference(_prev_heading, sim.plane.heading) * alpha
	_plane_view.pose(pos, heading)
	_smoke_view.refresh(sim)


func _remember_pose() -> void:
	_prev_pos = sim.plane.pos
	_prev_heading = sim.plane.heading


# Capture-only zigzag, used until the bots exist.
func _scripted_input(t: float) -> SimInput:
	if _args.get("script-input", "") != "zigzag":
		return SimInput.new()
	var target := Vector2(60.0 + 55.0 * t, 300.0 + 110.0 * signf(sin(t * 1.4)))
	return SimInput.make(target, t < 22.0)

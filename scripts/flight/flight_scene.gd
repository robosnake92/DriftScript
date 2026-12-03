class_name FlightScene extends Node2D

var flow: FlightFlow
var balance: Balance

var _args := CliArgs.current()
var _frozen := false
var _smoke_armed := false
var _shown_phase := FlightFlow.Phase.BRIEFING
var _prev_pos := Vector2.ZERO
var _prev_heading := 0.0

var _frame_view: FrameView
var _crowd_view: CrowdView
var _smoke_view: SmokeView
var _forecast_view: ForecastView
var _plane_view: PlaneView
var _overlay: ScoreOverlay
var _hud: Hud
var _briefing: BriefingCard
var _result: ResultPanel


func _ready() -> void:
	balance = GameFlow.balance
	var loaded := LevelLoader.load_level(GameFlow.level_id, balance)
	if not loaded.ok():
		push_error("level %s: %s" % [GameFlow.level_id, "; ".join(loaded.errors)])
		return
	var level := loaded.level
	flow = FlightFlow.new(level, balance)
	_build_views(level)
	_remember_pose()
	_apply_capture_args()


func _build_views(level: LevelDef) -> void:
	var sky := SkyView.new()
	add_child(sky)
	sky.setup(level.sky)
	_crowd_view = CrowdView.new()
	add_child(_crowd_view)
	_crowd_view.setup(level.seed_value, balance.crowd_count)
	_frame_view = FrameView.new()
	add_child(_frame_view)
	_frame_view.setup(flow.sim.layout)
	_smoke_view = SmokeView.new()
	add_child(_smoke_view)
	_smoke_view.setup(balance.max_particles)
	_forecast_view = ForecastView.new()
	add_child(_forecast_view)
	_plane_view = PlaneView.new()
	add_child(_plane_view)
	_overlay = ScoreOverlay.new()
	add_child(_overlay)
	_hud = Hud.new()
	add_child(_hud)
	_hud.setup(flow)
	var ui := CanvasLayer.new()
	add_child(ui)
	_result = ResultPanel.new()
	ui.add_child(_result)
	_result.retry_pressed.connect(_restart)
	_result.next_pressed.connect(GameFlow.leave_level)
	_result.select_pressed.connect(GameFlow.leave_level)
	_briefing = BriefingCard.new()
	ui.add_child(_briefing)
	_briefing.setup(level)
	_briefing.take_off.connect(_take_off)


func _take_off() -> void:
	flow.take_off()
	_smoke_armed = false
	_briefing.visible = false


func _restart() -> void:
	flow.restart()
	_smoke_armed = false
	_briefing.visible = false
	_result.hide_result()
	_overlay.hide_overlay()
	_smoke_view.clear()
	_forecast_view.reset()
	_crowd_view.reset()
	_shown_phase = FlightFlow.Phase.FLYING
	_remember_pose()


func _physics_process(_delta: float) -> void:
	if flow == null or _frozen:
		return
	if Input.is_action_just_pressed("restart"):
		_restart()
		return
	if flow.phase != FlightFlow.Phase.FLYING:
		return
	var smoke_down := Input.is_action_pressed("smoke")
	if not smoke_down:
		_smoke_armed = true
	var input := SimInput.make(get_global_mouse_position(), smoke_down and _smoke_armed)
	input.lens = Input.is_action_pressed("lens")
	_step(input)


func _step(input: SimInput) -> void:
	_remember_pose()
	var events := flow.step(input)
	_forecast_view.on_tick(flow.sim, input.lens)
	for event in events:
		if event.kind == SimEvent.Kind.REVEAL_MOMENT:
			Sfx.play("sfx_reveal_chime")
			_crowd_view.look_up(flow.sim.moment_ticks.find(event.tick))


func _process(delta: float) -> void:
	if flow == null:
		return
	if not _frozen:
		flow.advance(delta)
	if flow.phase != _shown_phase:
		_shown_phase = flow.phase
		if _shown_phase == FlightFlow.Phase.RESULT:
			_show_result(int(_args.get("moment", -1)))
	_frame_view.set_alpha(flow.frame_alpha() if flow.phase != FlightFlow.Phase.RESULT else 0.0)
	var flying := flow.phase == FlightFlow.Phase.FLYING
	var alpha := Engine.get_physics_interpolation_fraction() if flying and not _frozen else 1.0
	var sim := flow.sim
	_plane_view.pose(_prev_pos.lerp(sim.plane.pos, alpha),
		_prev_heading + angle_difference(_prev_heading, sim.plane.heading) * alpha)
	_forecast_view.visible = flow.reveal_clock < 0.0
	if flow.phase != FlightFlow.Phase.RESULT:
		_smoke_view.refresh(sim)
	if flow.phase == FlightFlow.Phase.RESULT:
		_overlay.modulate.a = flow.overlay_alpha()
		_result.modulate.a = flow.overlay_alpha()


func _show_result(moment: int) -> void:
	var sim := flow.sim
	var result := sim.result
	var index := result.worst_moment() if moment < 0 else clampi(moment, 0, result.moments.size() - 1)
	var report := result.moments[index]
	var draw_set := _overlay.show_moment(sim.layout, report)
	_smoke_view.draw_snapshot(sim.moment_positions[index], sim.smoke.emit_times, report.t, balance,
		draw_set.tints(sim.moment_positions[index].size()))
	_result.show_result(result)
	_crowd_view.react(result.stars)
	Sfx.play(["sfx_murmur", "sfx_applause_light", "sfx_cheer", "sfx_cheer"][result.stars])


func _remember_pose() -> void:
	_prev_pos = flow.sim.plane.pos
	_prev_heading = flow.sim.plane.heading


# Capture flags: --bot flies the level headlessly up to --at (or the outcome), --screen jumps
# to a screen, --lens forces the lens view.
func _apply_capture_args() -> void:
	if not _args.has("capture"):
		return
	_forecast_view.force_lens = _args.has("lens")
	var screen := str(_args.get("screen", ""))
	if screen == "briefing":
		_frozen = true
		return
	_take_off()
	if _args.has("bot") or screen == "result":
		var bot := BotRunner.make_bot(str(_args.get("bot", "null")), flow.level, balance)
		var until := float(_args.get("at", INF))
		while flow.sim.time() < until and flow.phase == FlightFlow.Phase.FLYING:
			_step(bot.input_for(flow.sim))
		_frozen = true
	if screen == "result":
		flow.skip_to_result()
	_remember_pose()

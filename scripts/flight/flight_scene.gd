class_name FlightScene extends Node2D

const CAPTURE_LENS_S := 1.5

var flow: FlightFlow
var balance: Balance

var _args := CliArgs.current()
var _frozen := false
var _smoke_armed := false
var _stroking := false
var _shown_phase := FlightFlow.Phase.BRIEFING
var _prev_pos := Vector2.ZERO
var _prev_heading := 0.0

var _wind_view: WindView
var _frame_view: FrameView
var _moment_strip: MomentStrip
var _pause: PauseMenu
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
	_wind_view = WindView.new()
	add_child(_wind_view)
	_wind_view.ink = UiStyle.sky_ink(level.sky)
	_wind_view.setup(flow.sim.wind, level.wind, balance, level.seed_value)
	_crowd_view = CrowdView.new()
	add_child(_crowd_view)
	_crowd_view.setup(level.seed_value, balance.crowd_count)
	_frame_view = FrameView.new()
	add_child(_frame_view)
	_frame_view.setup(flow.sim.layout, _window_drift(flow.sim))
	_smoke_view = SmokeView.new()
	add_child(_smoke_view)
	_smoke_view.setup(balance.max_particles)
	_forecast_view = ForecastView.new()
	add_child(_forecast_view)
	_plane_view = PlaneView.new()
	add_child(_plane_view)
	_overlay = ScoreOverlay.new()
	_overlay.ink = UiStyle.sky_ink(level.sky)
	add_child(_overlay)
	_moment_strip = MomentStrip.new()
	add_child(_moment_strip)
	_moment_strip.hide_strip()
	_moment_strip.selected.connect(_show_moment)
	_hud = Hud.new()
	add_child(_hud)
	_hud.setup(flow)
	var ui := CanvasLayer.new()
	add_child(ui)
	_result = ResultPanel.new()
	ui.add_child(_result)
	_result.retry_pressed.connect(_restart)
	_result.next_pressed.connect(func() -> void: GameFlow.advance_from(GameFlow.level_id))
	_result.select_pressed.connect(GameFlow.go_select)
	_briefing = BriefingCard.new()
	ui.add_child(_briefing)
	_briefing.setup(level)
	_briefing.take_off.connect(_take_off)
	_pause = PauseMenu.new()
	ui.add_child(_pause)
	_pause.pause_requested.connect(_open_pause)
	_pause.resume_pressed.connect(_resume)
	_pause.restart_pressed.connect(func() -> void:
		_resume()
		_restart())
	_pause.select_pressed.connect(_leave.bind(GameFlow.go_select))
	_pause.title_pressed.connect(_leave.bind(GameFlow.go_title))


# Each slot's displacement from the first to the last reveal moment; empty without a window.
func _window_drift(sim: FlightSim) -> Array[Vector2]:
	if flow.level.window <= 0.0:
		return []
	return Legibility.slot_offsets(sim.layout, sim.wind, sim.first_moment_time(), sim.end_time(), balance)


func _open_pause() -> void:
	if flow.phase != FlightFlow.Phase.FLYING:
		return
	get_tree().paused = true
	Sfx.stop_loops()
	_pause.open()


func _resume() -> void:
	get_tree().paused = false
	_smoke_armed = false
	_pause.close()


func _leave(destination: Callable) -> void:
	get_tree().paused = false
	destination.call()


func _exit_tree() -> void:
	Sfx.stop_loops()
	if get_tree() != null:
		get_tree().paused = false


func _take_off() -> void:
	flow.take_off()
	_smoke_armed = false
	_briefing.visible = false


func _restart() -> void:
	flow.restart()
	_smoke_armed = false
	_stroking = false
	_briefing.visible = false
	_result.hide_result()
	_overlay.hide_overlay()
	_moment_strip.hide_strip()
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
	input.undo = Input.is_action_just_pressed("undo")
	_step(input)


func _step(input: SimInput) -> void:
	_remember_pose()
	var events := flow.step(input)
	for event in events:
		match event.kind:
			SimEvent.Kind.STROKE_START:
				_stroking = true
			SimEvent.Kind.STROKE_END:
				_stroking = false
			SimEvent.Kind.UNDO:
				_forecast_view.on_undo(flow.sim)
				_remember_pose()
				_smoke_armed = false
				_stroking = false
	_forecast_view.on_tick(flow.sim)
	for event in events:
		if event.kind == SimEvent.Kind.REVEAL_MOMENT:
			Sfx.play("sfx_reveal_chime")
			_crowd_view.look_up(flow.sim.moment_ticks.find(event.tick))


func _unhandled_input(event: InputEvent) -> void:
	if flow == null or flow.phase != FlightFlow.Phase.RESULT:
		return
	if event.is_action_pressed("moment_next"):
		_moment_strip.step(1)
	elif event.is_action_pressed("moment_prev"):
		_moment_strip.step(-1)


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
	var airborne := flying and not get_tree().paused and not _frozen
	Sfx.set_loop("sfx_engine_loop", airborne)
	Sfx.set_loop("sfx_smoke_loop", airborne and _stroking)
	var alpha := Engine.get_physics_interpolation_fraction() if flying and not _frozen else 1.0
	var sim := flow.sim
	var animate := flow.phase == FlightFlow.Phase.BRIEFING or flow.phase == FlightFlow.Phase.FLYING
	_wind_view.tick(delta, sim.time(), animate)
	_wind_view.modulate.a = flow.frame_alpha()
	_plane_view.pose(_prev_pos.lerp(sim.plane.pos, alpha),
		_prev_heading + angle_difference(_prev_heading, sim.plane.heading) * alpha)
	_forecast_view.visible = flow.reveal_clock < 0.0
	_plane_view.visible = flow.phase != FlightFlow.Phase.RESULT
	if flow.phase != FlightFlow.Phase.RESULT:
		_smoke_view.refresh(sim)
	if flow.phase == FlightFlow.Phase.RESULT:
		_overlay.modulate.a = flow.overlay_alpha()
		_result.modulate.a = flow.overlay_alpha()
		_moment_strip.modulate.a = flow.overlay_alpha()


func _show_result(moment: int) -> void:
	var result := flow.sim.result
	var scores := PackedFloat32Array()
	for report in result.moments:
		scores.append(report.score)
	var index := result.worst_moment() if moment < 0 else clampi(moment, 0, result.moments.size() - 1)
	var thresholds := flow.level.stars if not flow.level.stars.is_empty() else balance.star_thresholds
	_moment_strip.show_moments(scores, index, thresholds)
	_overlay.thresholds = thresholds
	_show_moment(index)
	_result.show_result(result)
	GameFlow.record_result(flow.level.id, result.stars, result.legibility, flow.sim.layout.style)
	_crowd_view.react(result.stars)
	Sfx.play(["sfx_murmur", "sfx_applause_light", "sfx_cheer", "sfx_cheer"][result.stars])


func _show_moment(index: int) -> void:
	var sim := flow.sim
	var report := sim.result.moments[index]
	var draw_set := _overlay.show_moment(sim.layout, report)
	_smoke_view.draw_snapshot(sim.moment_positions[index], sim.smoke.emit_times, report.t, balance,
		draw_set.tints(sim.moment_positions[index].size()))


func _remember_pose() -> void:
	_prev_pos = flow.sim.plane.pos
	_prev_heading = flow.sim.plane.heading


# Capture flags: --bot flies the level headlessly up to --at (or the outcome), --screen jumps
# to a screen, --lens holds the lens for the last seconds of the fast-forward.
func _apply_capture_args() -> void:
	if not _args.has("capture"):
		return
	var screen := str(_args.get("screen", ""))
	if screen == "briefing":
		_frozen = true
		return
	_take_off()
	if _args.has("bot") or screen == "result":
		var bot := BotRunner.make_bot(str(_args.get("bot", "null")), flow.level, balance)
		var until := float(_args.get("at", INF))
		while flow.sim.time() < until and flow.phase == FlightFlow.Phase.FLYING:
			var input := bot.input_for(flow.sim)
			input.lens = _args.has("lens") and flow.sim.time() >= until - CAPTURE_LENS_S
			_step(input)
		_frozen = true
	if screen == "result":
		flow.skip_to_result()
	elif screen == "pause" or screen == "settings":
		_plane_view.pose(flow.sim.plane.pos, flow.sim.plane.heading)
		_open_pause()
		if screen == "settings":
			_pause.open_settings()
	_remember_pose()

class_name Balance extends Resource

@export var sim_hz: int = 30
@export var plane_speed: float = 100.0
@export var turn_rate_deg: float = 540.0
@export var cursor_deadzone: float = 6.0
@export var airspace: Rect2 = Rect2(20, 40, 1240, 520)
@export var smoke_r0: float = 5.0
@export var smoke_growth: float = 0.2
@export var smoke_alpha_min: float = 0.45
@export var smoke_fade_s: float = 90.0
@export var max_particles: int = 4000
@export var glyph_unit: float = 20.0
@export var letter_pitch: float = 110.0
@export var line_pitch: float = 160.0
@export var score_sample_spacing: float = 6.0
@export var cover_slack: float = 6.0
@export var stroke_tol: float = 14.0
@export var slot_margin_x: float = 15.0
@export var slot_margin_y: float = 20.0
@export var star_thresholds: PackedFloat32Array = PackedFloat32Array([0.45, 0.65, 0.80])
@export var solver_min_score: float = 0.85
@export var forecast_dt: float = 0.2
@export var lens_tail_s: float = 1.0
@export var max_snapshots: int = 32
@export var reveal_moments: int = 5
@export var moment_min_gap: float = 0.5
@export var wind_cap: float = 40.0
@export var window_deform_cap: float = 3.0
@export var thermal_ramp: float = 40.0
@export var solver_sample_spacing: float = 4.0
@export var solver_approach: float = 20.0
@export var solver_lookahead_ticks: int = 6
@export var solver_end_margin: float = 0.5
@export var sloppy_delay: float = 0.5
@export var sloppy_wobble_px: float = 6.0
@export var sloppy_wobble_hz: float = 0.2
@export var crowd_count: int = 120
@export var mote_count: int = 220


static func load_default() -> Balance:
	return load("res://data/balance.tres") as Balance

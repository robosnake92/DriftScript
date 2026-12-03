class_name Hud extends Node2D

const WORD_POS := Vector2(28.0, 28.0)
const COUNTDOWN_RIGHT := 1252.0
const STRIP := Rect2(340.0, 16.0, 600.0, 18.0)
const LENS_BAR := Rect2(1140.0, 566.0, 120.0, 8.0)
const DARK_SKY_LUMINANCE := 0.5
const GUST_FILL := Color(0x4A / 255.0, 0x5A / 255.0, 0x78 / 255.0, 0.55)
const BUMP_STEPS := 24

var _flow: FlightFlow
var _ink: Color = UiStyle.INK


func setup(flow: FlightFlow) -> void:
	_flow = flow
	_ink = UiStyle.PAPER if Skies.colors(flow.level.sky)[0].get_luminance() < DARK_SKY_LUMINANCE \
		else UiStyle.INK
	queue_redraw()


func _process(_delta: float) -> void:
	if _flow == null:
		return
	visible = _flow.phase != FlightFlow.Phase.RESULT
	modulate.a = _flow.hud_alpha()
	queue_redraw()


func _draw() -> void:
	if _flow == null:
		return
	var word := _flow.level.word.replace("|", " / ")
	draw_string(UiStyle.ui(700), WORD_POS, word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 22, _ink)
	_draw_gust_strip()
	_draw_lens_bar()
	var remaining := _flow.seconds_to_next_moment()
	var grown := 1.0 + 0.5 * _flow.hud_emphasis()
	var digits := "%.1f" % remaining if remaining < 10.0 else "%d" % ceili(remaining)
	var size := roundi(44.0 * grown)
	var font := UiStyle.hand(700)
	var baseline := 42.0 + 8.0 * (grown - 1.0) * 2.0
	var width := font.get_string_size(digits, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x
	draw_string(font, Vector2(COUNTDOWN_RIGHT - width, baseline), digits,
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, _ink)
	draw_string(UiStyle.ui(), Vector2(0.0, baseline - 6.0), Strings.REVEAL_IN,
		HORIZONTAL_ALIGNMENT_RIGHT, COUNTDOWN_RIGHT - width - 10.0, 15, Color(_ink, 0.7))


# Timeline from take-off (left) to the last reveal moment (right).
func _draw_gust_strip() -> void:
	var sim := _flow.sim
	var span := sim.end_time()
	draw_rect(STRIP, Color(_ink, 0.10))
	var cap := _flow.balance.wind_cap
	for gust in _flow.level.wind.gusts:
		var strength := clampf(Vector2(gust.u, gust.v).length() / cap, 0.0, 1.0)
		var height := STRIP.size.y * strength
		var x0 := STRIP.position.x + gust.t0 / span * STRIP.size.x
		var width := gust.dur / span * STRIP.size.x
		var outline := PackedVector2Array()
		outline.append(Vector2(x0, STRIP.end.y))
		for k in range(BUMP_STEPS + 1):
			var f := float(k) / BUMP_STEPS
			outline.append(Vector2(x0 + f * width, STRIP.end.y - height * pow(sin(PI * f), 2.0)))
		outline.append(Vector2(x0 + width, STRIP.end.y))
		draw_colored_polygon(outline, GUST_FILL)
		var direction := Vector2(gust.u, gust.v).normalized()
		var centre := Vector2(x0 + width * 0.5, STRIP.position.y + STRIP.size.y * 0.5)
		var side := direction.orthogonal() * 3.0
		var tip := centre + direction * 6.0
		draw_line(centre - direction * 6.0, tip, UiStyle.PAPER, 1.5, true)
		draw_line(tip, tip - direction * 4.0 + side, UiStyle.PAPER, 1.5, true)
		draw_line(tip, tip - direction * 4.0 - side, UiStyle.PAPER, 1.5, true)
	draw_rect(STRIP, Color(_ink, 0.5), false, 1.0)
	for moment_tick in sim.moment_ticks:
		var x := STRIP.position.x + moment_tick * sim.dt() / span * STRIP.size.x
		draw_line(Vector2(x, STRIP.position.y - 2.0), Vector2(x, STRIP.end.y), _ink, 1.5)
		draw_circle(Vector2(x, STRIP.position.y - 7.0), 2.5, _ink)
		draw_line(Vector2(x, STRIP.position.y - 4.5), Vector2(x, STRIP.position.y - 2.0), _ink, 2.5)
	var now := STRIP.position.x + clampf(sim.time() / span, 0.0, 1.0) * STRIP.size.x
	draw_line(Vector2(now, STRIP.position.y - 3.0), Vector2(now, STRIP.end.y + 3.0), UiStyle.MARKER, 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(now - 4.0, STRIP.end.y + 7.0),
		Vector2(now + 4.0, STRIP.end.y + 7.0), Vector2(now, STRIP.end.y + 2.0)]), UiStyle.MARKER)


func _draw_lens_bar() -> void:
	var sim := _flow.sim
	if sim.lens_total_ticks <= 0:
		return
	draw_string(UiStyle.ui(600), Vector2(LENS_BAR.position.x - 40.0, LENS_BAR.end.y), Strings.LENS_BAR,
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, Color(_ink, 0.8))
	draw_rect(LENS_BAR, Color(_ink, 0.2))
	draw_rect(Rect2(LENS_BAR.position, Vector2(LENS_BAR.size.x * sim.lens_fraction(), LENS_BAR.size.y)),
		UiStyle.MARKER)
	draw_rect(LENS_BAR, Color(_ink, 0.6), false, 1.0)

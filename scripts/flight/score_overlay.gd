class_name ScoreOverlay extends Node2D

const GHOST_COLOR := Color(0x33 / 255.0, 0x40 / 255.0, 0x4F / 255.0, 0.35)
const SAMPLE_RADIUS := 1.5
const BAR_SIZE := Vector2(70.0, 6.0)
const BAR_OFFSET := Vector2(5.0, 10.0)

# Everything the overlay draws, taken from a MomentReport and nothing else.
class DrawSet extends RefCounted:
	var covered := PackedVector2Array()
	var gaps := PackedVector2Array()
	var on_letter := PackedInt32Array()
	var stray := PackedInt32Array()
	var outside := PackedInt32Array()

	# One SmokeView.Tint per particle index.
	func tints(particle_count: int) -> PackedByteArray:
		var out := PackedByteArray()
		out.resize(particle_count)
		for i in stray:
			out[i] = SmokeView.Tint.STRAY
		for i in outside:
			out[i] = SmokeView.Tint.OUTSIDE
		return out


var ink: Color = UiStyle.INK
var thresholds := PackedFloat32Array([0.45, 0.65, 0.80])
var _layout: WordLayout
var _report: Legibility.MomentReport
var _set: DrawSet


static func build(report: Legibility.MomentReport) -> DrawSet:
	var set := DrawSet.new()
	for letter in report.letters:
		for k in letter.samples.size():
			if letter.covered[k] == 1:
				set.covered.append(letter.samples[k])
			else:
				set.gaps.append(letter.samples[k])
		for k in letter.region_particles.size():
			if letter.on_letter[k] == 1:
				set.on_letter.append(letter.region_particles[k])
			else:
				set.stray.append(letter.region_particles[k])
	set.outside = report.outside
	return set


func show_moment(layout: WordLayout, report: Legibility.MomentReport) -> DrawSet:
	_layout = layout
	_report = report
	_set = build(report)
	queue_redraw()
	return _set


func hide_overlay() -> void:
	_report = null
	queue_redraw()


func _draw() -> void:
	if _report == null:
		return
	for s in _report.letters.size():
		for stroke in _layout.strokes_world(_layout.slots[s], _report.slot_offset[s]):
			draw_polyline(stroke, GHOST_COLOR, 2.0, true)
	for p in _set.gaps:
		draw_circle(p, SAMPLE_RADIUS, UiStyle.GAP)
	for p in _set.covered:
		draw_circle(p, SAMPLE_RADIUS, UiStyle.HIT)
	for letter in _report.letters:
		_draw_letter_score(letter)


func _draw_letter_score(letter: Legibility.LetterReport) -> void:
	var origin := letter.slot_box.position + Vector2(0.0, letter.slot_box.size.y) + BAR_OFFSET
	draw_rect(Rect2(origin, BAR_SIZE), Color(ink, 0.2))
	var fill := UiStyle.HIT if letter.score >= thresholds[1] else (UiStyle.STAR if letter.score >= thresholds[0] else UiStyle.GAP)
	draw_rect(Rect2(origin, Vector2(BAR_SIZE.x * clampf(letter.score, 0.0, 1.0), BAR_SIZE.y)), fill)
	var captions := Rect2(origin + Vector2(0.0, 12.0), Vector2(BAR_SIZE.x + 10.0, 30.0))
	for other in _report.letters:
		if other != letter and other.slot_box.intersects(captions):
			return
	var font := UiStyle.ui(600)
	var color := Color(ink, 0.85)
	draw_string(font, origin + Vector2(0.0, 22.0), Strings.COVERED % roundi(letter.coverage * 100.0),
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, color)
	draw_string(font, origin + Vector2(0.0, 35.0), Strings.ON_LETTER % roundi(letter.precision * 100.0),
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, color)

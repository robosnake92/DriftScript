extends TestCase

const ORIGIN := Vector2(200, 200)


func _level(word: String) -> LevelDef:
	var lv := LevelDef.new()
	lv.id = "lvl_00_test"
	lv.word = word
	lv.origin = ORIGIN
	lv.reveal = 10.0
	return lv


# Radius 0.5 and no slack: a particle covers only a sample it sits on.
func _tight() -> Balance:
	var b := Balance.new()
	b.smoke_r0 = 0.5
	b.smoke_growth = 0.0
	b.cover_slack = 0.0
	return b


func _score(layout: WordLayout, points: PackedVector2Array, balance: Balance,
		offsets: Array[Vector2] = []) -> Legibility.MomentReport:
	var times := PackedFloat32Array()
	times.resize(points.size())
	times.fill(10.0)
	if offsets.is_empty():
		offsets = Legibility.zero_offsets(layout)
	return Legibility.score_moment(layout, points, times, 10.0, offsets, balance)


func _on_samples(layout: WordLayout, slot: int, shift: Vector2 = Vector2.ZERO) -> PackedVector2Array:
	var out := PackedVector2Array()
	for s in layout.slots[slot].samples:
		out.append(s + layout.slots[slot].box.position + shift)
	return out


func test_perfect_letter_scores_one() -> void:
	var b := Balance.new()
	var layout := WordLayout.new(_level("H"), b)
	var r := _score(layout, _on_samples(layout, 0), b)
	check_near(r.letters[0].coverage, 1.0, 1e-6, "coverage")
	check_near(r.letters[0].precision, 1.0, 1e-6, "precision")
	check_near(r.score, 1.0, 1e-6, "moment score")
	check_eq(r.letters[0].covered.count(1), r.letters[0].samples.size(), "every sample covered")


func test_no_particles_score_zero() -> void:
	var b := Balance.new()
	var layout := WordLayout.new(_level("HI"), b)
	var r := _score(layout, PackedVector2Array(), b)
	check_eq(r.score, 0.0, "score")
	check_eq(r.letters[0].precision, 0.0, "precision without particles")


func test_smoke_far_from_the_strokes_scores_zero() -> void:
	var b := Balance.new()
	var layout := WordLayout.new(_level("H"), b)
	var corner := layout.slots[0].box.position + Vector2(-12, -15)
	var points := PackedVector2Array()
	for i in 20:
		points.append(corner)
	var r := _score(layout, points, b)
	check_eq(r.letters[0].region_particles.size(), 20, "particles are in the region")
	check_eq(r.letters[0].coverage, 0.0, "coverage")
	check_eq(r.letters[0].precision, 0.0, "precision")
	check_eq(r.letters[0].on_letter.count(1), 0, "all stray")


func test_half_the_samples_covered() -> void:
	var b := _tight()
	var layout := WordLayout.new(_level("H"), b)
	var all := _on_samples(layout, 0)
	var chosen := all.slice(0, all.size() / 2)
	var expected := 0
	for s in all:
		for p in chosen:
			if s.distance_to(p) <= 0.5:
				expected += 1
				break
	var r := _score(layout, chosen, b)
	check_near(r.letters[0].coverage, float(expected) / all.size(), 1e-6, "coverage matches a brute-force count")
	check(r.letters[0].coverage > 0.45 and r.letters[0].coverage < 0.6, "about half covered")
	check_near(r.letters[0].precision, 1.0, 1e-6, "no stray smoke")
	check_near(r.score, r.letters[0].coverage, 1e-6, "score is coverage")


func test_equal_stray_count_halves_precision() -> void:
	var b := Balance.new()
	var layout := WordLayout.new(_level("H"), b)
	var points := _on_samples(layout, 0)
	var n := points.size()
	var origin := layout.slots[0].box.position
	var corners := [Vector2(-12, -15), Vector2(92, -15), Vector2(-12, 135), Vector2(92, 135)]
	for i in n:
		points.append(origin + corners[i % 4])
	var r := _score(layout, points, b)
	check_near(r.letters[0].precision, 0.5, 1e-6, "precision")
	check_near(r.letters[0].coverage, 1.0, 1e-6, "coverage")
	check_near(r.score, 0.5, 1e-6, "score")
	check_eq(r.letters[0].on_letter.count(0), n, "stray count")


func test_smoke_outside_every_region_is_ignored() -> void:
	var b := Balance.new()
	var layout := WordLayout.new(_level("HI"), b)
	var base := _on_samples(layout, 0)
	base.append_array(_on_samples(layout, 1))
	var clean := _score(layout, base, b)
	var noisy := base.duplicate()
	for i in 100:
		noisy.append(Vector2(900, 600) + Vector2(i, 0))
	var r := _score(layout, noisy, b)
	check_near(r.score, clean.score, 1e-9, "score unchanged")
	check_eq(r.outside.size(), 100, "outside set")


func test_overlapping_regions_use_the_nearest_centre() -> void:
	var b := Balance.new()
	b.slot_margin_x = 30.0
	var layout := WordLayout.new(_level("HH"), b)
	var y := layout.slots[0].box.position.y + 60.0
	var x0 := layout.slots[0].box.position.x
	var points := PackedVector2Array([Vector2(x0 + 85.0, y), Vector2(x0 + 105.0, y)])
	var r := _score(layout, points, b)
	check_eq(r.letters[0].region_particles, PackedInt32Array([0]), "x = 85 belongs to the first slot")
	check_eq(r.letters[1].region_particles, PackedInt32Array([1]), "x = 105 belongs to the second slot")


func test_window_offsets_follow_uniform_wind() -> void:
	var b := Balance.new()
	var level := _level("HI")
	level.wind.base = Vector2(12, 0)
	var layout := WordLayout.new(level, b)
	var wind := WindField.new(level.wind, b)
	var offsets := Legibility.slot_offsets(layout, wind, 10.0, 16.0, b)
	for off in offsets:
		check_vec_near(off, Vector2(72, 0), 0.01, "offset equals the advected centre displacement")
	var moved := _on_samples(layout, 0, Vector2(72, 0))
	moved.append_array(_on_samples(layout, 1, Vector2(72, 0)))
	check_near(_score(layout, moved, b, offsets).score, 1.0, 1e-6, "moved frame reads perfectly")
	check(_score(layout, moved, b).score < 0.9, "the unmoved frame does not")


func test_star_thresholds() -> void:
	var t := Balance.new().star_thresholds
	check_eq(Legibility.stars_for(0.449, t), 0, "0.449")
	check_eq(Legibility.stars_for(0.45, t), 1, "0.45")
	check_eq(Legibility.stars_for(0.65, t), 2, "0.65")
	check_eq(Legibility.stars_for(0.80, t), 3, "0.80")

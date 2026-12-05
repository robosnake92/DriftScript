extends TestCase


func test_every_letter_has_a_glyph() -> void:
	var total := 0.0
	for code in range(65, 91):
		var ch := char(code)
		check(Glyphs.has_glyph(ch), "glyph %s exists" % ch)
		check(not Glyphs.strokes(ch).is_empty(), "glyph %s has strokes" % ch)
		total += Glyphs.length(ch)
	check_near(total / 26.0, 15.61, 0.01, "mean template length")


func test_template_lengths() -> void:
	for ch in ["I", "L", "T"]:
		check_near(Glyphs.length(ch), 10.0, 0.01, "length of %s" % ch)
	check_near(Glyphs.length("O"), 17.66, 0.01, "length of O")
	check_near(Glyphs.length("B"), 22.14, 0.01, "length of B")


func test_points_stay_inside_the_grid() -> void:
	for code in range(65, 91):
		for stroke in Glyphs.strokes(char(code)):
			for pt in stroke:
				check(pt.x >= 0.0 and pt.x <= 4.3 + 1e-4 and pt.y >= 0.0 and pt.y <= 6.3 + 1e-4,
					"%s point %s inside the grid" % [char(code), pt])


func test_cursive_letters_join() -> void:
	Glyphs.style = Glyphs.Style.CURSIVE
	for code in range(65, 91):
		var ch := char(code)
		var strokes := Glyphs.strokes(ch)
		check(not strokes.is_empty(), "cursive %s has strokes" % ch)
		if strokes.is_empty():
			continue
		var main := strokes[0]
		check_vec_near(main[0], Vector2(-0.75, 3.015), 1e-3, "cursive %s enters at the join" % ch)
		check_vec_near(main[main.size() - 1], Vector2(4.75, 3.015), 1e-3, "cursive %s leaves at the join" % ch)
		for stroke in strokes:
			for pt in stroke:
				check(pt.x >= -0.75 - 1e-4 and pt.x <= 4.75 + 1e-4 and pt.y >= 0.0 and pt.y <= 6.3,
					"cursive %s point %s inside the slot and its half gaps" % [ch, pt])
	Glyphs.style = Glyphs.Style.PRINT
	check_near(Glyphs.length("O"), 17.66, 0.01, "print table is back after switching")


func test_layout_keeps_its_lettering() -> void:
	var balance := Balance.load_default()
	var level := LevelLoader.load_level("lvl_00_calm", balance).level
	var layout := WordLayout.new(level, balance)
	var before := layout.strokes_world(layout.slots[0])
	Glyphs.style = Glyphs.Style.CURSIVE
	var after := layout.strokes_world(layout.slots[0])
	var cursive := WordLayout.new(level, balance)
	Glyphs.style = Glyphs.Style.PRINT
	check(before == after, "a built layout ignores a later style change")
	check(cursive.slots[0].strokes != layout.slots[0].strokes, "a new layout uses the new style")


func test_resample_spacing() -> void:
	var line := PackedVector2Array([Vector2.ZERO, Vector2(60, 0)])
	var out := Glyphs.resample(line, 6.0)
	check_eq(out.size(), 11, "ten intervals of 6 px")
	check_vec_near(out[10], Vector2(60, 0), 1e-4, "endpoint kept")


func test_reveal_moments() -> void:
	var balance := Balance.load_default()
	var level := LevelLoader.load_level("lvl_00_spike_window", balance).level
	var ticks := Reveal.moment_ticks(level, balance)
	check_eq(ticks.size(), 5, "five moments")
	check_eq(ticks[0], 44 * 30, "first moment at T")
	check_eq(ticks[4], 50 * 30, "last moment at T + W")
	for i in range(1, ticks.size()):
		check(ticks[i] - ticks[i - 1] >= 15, "moments at least 0.5 s apart")
	check(ticks == Reveal.moment_ticks(level, balance), "same seed, same moments")
	var single := LevelLoader.load_level("lvl_00_spike_steady", balance).level
	check_eq(Reveal.moment_ticks(single, balance).size(), 1, "single reveal")

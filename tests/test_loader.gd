extends TestCase

var _balance := Balance.load_default()


func _fixture_dict() -> Dictionary:
	var json := JSON.new()
	json.parse(FileAccess.get_file_as_string("res://data/levels/lvl_00_mixed.json"))
	return json.data


func test_fixtures_load() -> void:
	for id in ["lvl_00_calm", "lvl_00_mixed"]:
		var r := LevelLoader.load_level(id, _balance)
		check(r.ok(), "%s errors: %s" % [id, r.errors])
		check_eq(r.level.id, id, "id")
	var mixed := LevelLoader.load_level("lvl_00_mixed", _balance).level
	check_eq(mixed.word, "AZ", "word")
	check_eq(mixed.wind.thermals.size(), 1, "thermals")
	check_eq(mixed.wind.shear.size(), 2, "shear knots")
	check_eq(mixed.wind.gusts.size(), 1, "gusts")
	check_eq(mixed.lens_seconds, 4.0, "lens seconds")
	check(LevelLoader.load_level("lvl_00_calm", _balance).level.lens_full, "full lens")


func test_lowercase_word_is_an_error() -> void:
	var d := _fixture_dict()
	d["word"] = "Az"
	check(not LevelLoader.parse_dict(d, _balance).ok(), "lowercase letter")
	d["word"] = "A1"
	check(not LevelLoader.parse_dict(d, _balance).ok(), "digit")
	d["word"] = "SEE YOU|NEXT YEAR"
	d["origin"] = [150, 90]
	check(LevelLoader.parse_dict(d, _balance).ok(), "spaces and line breaks are fine")


func test_wind_over_cap_is_an_error() -> void:
	var d := _fixture_dict()
	d["wind"] = {"base": [45, 0]}
	var r := LevelLoader.parse_dict(d, _balance)
	check(not r.ok(), "wind over the cap")
	check(" ".join(r.errors).contains("cap"), "error names the cap")


func test_malformed_json_is_an_error() -> void:
	var r := LevelLoader.parse_text("{\"id\": ", _balance)
	check(not r.ok(), "malformed JSON")


func test_missing_file_is_an_error() -> void:
	check(not LevelLoader.load_level("lvl_99_missing", _balance).ok(), "missing file")


func test_bad_fields_are_errors() -> void:
	var d := _fixture_dict()
	d["lens"] = "half"
	check(not LevelLoader.parse_dict(d, _balance).ok(), "bad lens")
	d = _fixture_dict()
	d["sky"] = "sky_green"
	check(not LevelLoader.parse_dict(d, _balance).ok(), "unknown sky")
	d = _fixture_dict()
	d["origin"] = [1]
	check(not LevelLoader.parse_dict(d, _balance).ok(), "bad origin")


func _window_dict() -> Dictionary:
	var json := JSON.new()
	json.parse(FileAccess.get_file_as_string("res://data/levels/lvl_00_spike_window.json"))
	return json.data


func test_window_fixture_passes_the_static_rules() -> void:
	var r := LevelLoader.parse_dict(_window_dict(), _balance)
	check(r.ok(), "window fixture errors: %s" % [r.errors])


func test_window_breaking_the_deformation_budget_is_an_error() -> void:
	var d := _window_dict()
	d["wind"] = {"shear": [[150, 20], [450, -20]]}
	var r := LevelLoader.parse_dict(d, _balance)
	check(not r.ok(), "steep shear over a window")
	check(" ".join(r.errors).contains("deformation"), "error names the deformation budget")
	d["window"] = 0.0
	check(LevelLoader.parse_dict(d, _balance).ok(), "the budget only applies to windows")


func test_frame_outside_the_sky_is_an_error() -> void:
	for origin in [[10, 160], [470, 20], [1000, 160], [470, 500]]:
		var d := _window_dict()
		d["origin"] = origin
		var r := LevelLoader.parse_dict(d, _balance)
		check(not r.ok(), "origin %s" % [origin])
		check(" ".join(r.errors).contains("frame"), "error names the frame for %s" % [origin])


func test_missing_or_long_framing_string_is_an_error() -> void:
	var d := _window_dict()
	d["id"] = "lvl_77_nothing"
	var r := LevelLoader.parse_dict(d, _balance)
	check(not r.ok(), "no framing string for level 77")
	check(" ".join(r.errors).contains("framing"), "error names the framing string")
	for number in Strings.FRAME:
		check(Strings.frame(number).length() <= LevelLoader.MAX_FRAMING_CHARS, "framing line %s fits" % number)

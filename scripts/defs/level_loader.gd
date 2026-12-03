class_name LevelLoader extends RefCounted

const LEVEL_DIR := "res://data/levels/"
const FRAME_BOUNDS := Rect2(40.0, 60.0, 1200.0, 480.0)
const MAX_FRAMING_CHARS := 70

class Result extends RefCounted:
	var level: LevelDef
	var errors := PackedStringArray()

	func ok() -> bool:
		return errors.is_empty()


static func load_level(id: String, balance: Balance = null) -> Result:
	var path := LEVEL_DIR + id + ".json"
	if not FileAccess.file_exists(path):
		var missing := Result.new()
		missing.errors.append("%s: file not found" % path)
		return missing
	var result := parse_text(FileAccess.get_file_as_string(path), balance)
	if result.level != null and result.level.id != id:
		result.errors.append("%s: id '%s' does not match the file name" % [id, result.level.id])
	return result


static func parse_text(text: String, balance: Balance = null) -> Result:
	var json := JSON.new()
	if json.parse(text) != OK:
		var bad := Result.new()
		bad.errors.append("malformed JSON: %s (line %d)" % [json.get_error_message(), json.get_error_line()])
		return bad
	if typeof(json.data) != TYPE_DICTIONARY:
		var wrong := Result.new()
		wrong.errors.append("level JSON must be an object")
		return wrong
	return parse_dict(json.data, balance)


static func parse_dict(d: Dictionary, balance: Balance = null) -> Result:
	if balance == null:
		balance = Balance.load_default()
	var r := Result.new()
	var lv := LevelDef.new()
	r.level = lv
	lv.id = str(d.get("id", ""))
	if lv.id.is_empty():
		r.errors.append("missing id")

	lv.word = str(d.get("word", ""))
	_check_word(lv, r.errors)

	lv.origin = _vec(d, "origin", r.errors)
	lv.start = _vec(d, "start", r.errors)
	lv.glyph_unit = _num(d, "glyph_unit", balance.glyph_unit, r.errors)
	lv.reveal = _num(d, "reveal", -1.0, r.errors)
	if lv.reveal <= 0.0:
		r.errors.append("reveal must be positive")
	lv.window = _num(d, "window", 0.0, r.errors)
	if lv.window < 0.0:
		r.errors.append("window must not be negative")
	lv.seed_value = int(_num(d, "seed", 0.0, r.errors))
	lv.start_heading_deg = _num(d, "start_heading_deg", 0.0, r.errors)
	lv.sky = str(d.get("sky", "sky_noon"))
	if not Skies.has(lv.sky):
		r.errors.append("unknown sky '%s'" % lv.sky)
	lv.first_order = bool(d.get("first_order", false))

	var lens: Variant = d.get("lens", "full")
	if typeof(lens) == TYPE_STRING and lens == "full":
		lv.lens_full = true
	elif typeof(lens) == TYPE_FLOAT or typeof(lens) == TYPE_INT:
		lv.lens_seconds = float(lens)
		if lv.lens_seconds <= 0.0:
			r.errors.append("lens seconds must be positive")
	else:
		r.errors.append("lens must be \"full\" or a number of seconds")

	var stars: Variant = d.get("stars", null)
	if stars != null:
		if typeof(stars) == TYPE_ARRAY and stars.size() == 3:
			for s in stars:
				lv.stars.append(float(s))
			if not (lv.stars[0] < lv.stars[1] and lv.stars[1] < lv.stars[2]):
				r.errors.append("stars must be ascending")
		else:
			r.errors.append("stars must be null or three numbers")

	lv.wind = _parse_wind(d.get("wind", {}), r.errors)
	if r.errors.is_empty():
		_check_wind_cap(lv, balance, r.errors)
		_check_frame(lv, balance, r.errors)
		_check_window_deformation(lv, balance, r.errors)
		_check_framing_string(lv, r.errors)
	return r


static func _check_word(lv: LevelDef, errors: PackedStringArray) -> void:
	if lv.word.is_empty():
		errors.append("word is empty")
	for i in lv.word.length():
		var c := lv.word[i]
		var code := c.unicode_at(0)
		if not ((code >= 65 and code <= 90) or c == " " or c == "|"):
			errors.append("word has invalid character '%s'" % c)
			return


static func _vec(d: Dictionary, key: String, errors: PackedStringArray) -> Vector2:
	var v: Variant = d.get(key, null)
	if typeof(v) != TYPE_ARRAY or v.size() != 2:
		errors.append("%s must be [x, y]" % key)
		return Vector2.ZERO
	return Vector2(float(v[0]), float(v[1]))


static func _num(d: Dictionary, key: String, fallback: float, errors: PackedStringArray) -> float:
	if not d.has(key):
		return fallback
	var v: Variant = d[key]
	if typeof(v) != TYPE_FLOAT and typeof(v) != TYPE_INT:
		errors.append("%s must be a number" % key)
		return fallback
	return float(v)


static func _parse_wind(raw: Variant, errors: PackedStringArray) -> LevelDef.WindDef:
	var w := LevelDef.WindDef.new()
	if typeof(raw) != TYPE_DICTIONARY:
		errors.append("wind must be an object")
		return w
	var d: Dictionary = raw
	if d.has("base"):
		w.base = _vec(d, "base", errors)
	if d.has("shear"):
		var shear: Variant = d["shear"]
		if typeof(shear) != TYPE_ARRAY:
			errors.append("shear must be a list of [y, u] knots")
		else:
			for knot in shear:
				if typeof(knot) != TYPE_ARRAY or knot.size() != 2:
					errors.append("shear knot must be [y, u]")
					continue
				w.shear.append(Vector2(float(knot[0]), float(knot[1])))
			for i in range(1, w.shear.size()):
				if w.shear[i].x <= w.shear[i - 1].x:
					errors.append("shear knots must have ascending y")
					break
	if d.has("thermals"):
		var thermals: Variant = d["thermals"]
		if typeof(thermals) != TYPE_ARRAY:
			errors.append("thermals must be a list")
		else:
			for entry in thermals:
				if typeof(entry) != TYPE_DICTIONARY:
					errors.append("thermal must be an object")
					continue
				var th := LevelDef.ThermalDef.new()
				th.x = _num(entry, "x", 0.0, errors)
				th.sigma = _num(entry, "sigma", 1.0, errors)
				th.lift = _num(entry, "lift", 0.0, errors)
				th.top = _num(entry, "top", 0.0, errors)
				th.bottom = _num(entry, "bottom", 0.0, errors)
				if th.sigma <= 0.0 or th.bottom <= th.top:
					errors.append("thermal needs sigma > 0 and bottom > top")
					continue
				w.thermals.append(th)
	if d.has("gusts"):
		var gusts: Variant = d["gusts"]
		if typeof(gusts) == TYPE_DICTIONARY:
			w.gusts = GustSchedule.generate(gusts, errors)
		elif typeof(gusts) == TYPE_ARRAY:
			for entry in gusts:
				if typeof(entry) != TYPE_DICTIONARY:
					errors.append("gust must be an object")
					continue
				var g := LevelDef.GustDef.new()
				g.t0 = _num(entry, "t0", 0.0, errors)
				g.dur = _num(entry, "dur", 1.0, errors)
				g.u = _num(entry, "u", 0.0, errors)
				g.v = _num(entry, "v", 0.0, errors)
				if g.dur <= 0.0:
					errors.append("gust dur must be positive")
					continue
				w.gusts.append(g)
		else:
			errors.append("gusts must be a list or a generator object")
	return w


# Samples the airspace on a 40 px grid at 1 s steps.
static func _check_wind_cap(lv: LevelDef, balance: Balance, errors: PackedStringArray) -> void:
	var field := WindField.new(lv.wind, balance)
	var area := balance.airspace
	var worst := 0.0
	var t := 0.0
	while t <= lv.end_time():
		var x := area.position.x
		while x <= area.end.x:
			var y := area.position.y
			while y <= area.end.y:
				worst = maxf(worst, field.at(Vector2(x, y), t).length())
				y += 40.0
			x += 40.0
		t += 1.0
	if worst > balance.wind_cap:
		errors.append("wind speed %.1f exceeds the cap %.1f" % [worst, balance.wind_cap])


# Every slot box must lie inside the readable part of the sky at the first reveal moment.
static func _check_frame(lv: LevelDef, balance: Balance, errors: PackedStringArray) -> void:
	var layout := WordLayout.new(lv, balance)
	for slot in layout.slots:
		if not FRAME_BOUNDS.encloses(slot.box):
			errors.append("slot '%s' at %s lies outside the frame bounds" % [slot.ch, slot.box.position])
			return


# During a reveal window the horizontal wind may differ by at most `window_deform_cap` between
# the top and the bottom of any slot, or the word shears apart faster than it can be read.
static func _check_window_deformation(lv: LevelDef, balance: Balance, errors: PackedStringArray) -> void:
	if lv.window <= 0.0:
		return
	var field := WindField.new(lv.wind, balance)
	var layout := WordLayout.new(lv, balance)
	var worst := 0.0
	var t := lv.reveal
	while t <= lv.end_time() + 0.001:
		for slot in layout.slots:
			var x := slot.centre.x
			var top := field.at(Vector2(x, slot.box.position.y), t).x
			var bottom := field.at(Vector2(x, slot.box.end.y), t).x
			worst = maxf(worst, absf(top - bottom))
		t += 0.5
	if worst > balance.window_deform_cap:
		errors.append("window deformation %.1f px/s exceeds the budget %.1f" % [worst, balance.window_deform_cap])


static func _check_framing_string(lv: LevelDef, errors: PackedStringArray) -> void:
	var line := Strings.frame(lv.level_number())
	if line.is_empty():
		errors.append("no framing string for level %s" % lv.level_number())
	elif line.length() > MAX_FRAMING_CHARS:
		errors.append("framing string for level %s is %d characters (max %d)" % [
			lv.level_number(), line.length(), MAX_FRAMING_CHARS])

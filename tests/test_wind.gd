extends TestCase

var _balance := Balance.load_default()


func _field(def: LevelDef.WindDef) -> WindField:
	return WindField.new(def, _balance)


func _thermal(x: float, sigma: float, lift: float, top: float, bottom: float) -> LevelDef.ThermalDef:
	var th := LevelDef.ThermalDef.new()
	th.x = x
	th.sigma = sigma
	th.lift = lift
	th.top = top
	th.bottom = bottom
	return th


func _gust(t0: float, dur: float, u: float, v: float) -> LevelDef.GustDef:
	var g := LevelDef.GustDef.new()
	g.t0 = t0
	g.dur = dur
	g.u = u
	g.v = v
	return g


func test_base_is_exact() -> void:
	var def := LevelDef.WindDef.new()
	def.base = Vector2(12.0, -3.0)
	var field := _field(def)
	check_vec_near(field.at(Vector2(100, 100), 0.0), Vector2(12.0, -3.0), 0.0, "base at origin")
	check_vec_near(field.at(Vector2(900, 500), 33.0), Vector2(12.0, -3.0), 0.0, "base elsewhere")


func test_shear() -> void:
	var def := LevelDef.WindDef.new()
	def.shear = [Vector2(200, 18), Vector2(300, 6)]
	var field := _field(def)
	check_near(field.at(Vector2(0, 200), 0.0).x, 18.0, 1e-4, "knot 1")
	check_near(field.at(Vector2(0, 300), 0.0).x, 6.0, 1e-4, "knot 2")
	check_near(field.at(Vector2(0, 250), 0.0).x, 12.0, 1e-4, "midpoint is the mean")
	check_near(field.at(Vector2(0, 100), 0.0).x, 18.0, 1e-4, "above the range")
	check_near(field.at(Vector2(0, 500), 0.0).x, 6.0, 1e-4, "below the range")
	check_near(field.at(Vector2(0, 250), 0.0).y, 0.0, 0.0, "shear is horizontal only")
	var f := (237.5 - 200.0) / 100.0
	var exact := lerpf(18.0, 6.0, f * f * (3.0 - 2.0 * f))
	check_near(field.at(Vector2(0, 237.5), 0.0).x, exact, 0.05, "between lookup entries")


func test_thermal() -> void:
	var def := LevelDef.WindDef.new()
	def.thermals = [_thermal(700.0, 60.0, 25.0, 80.0, 560.0)]
	var field := _field(def)
	check_near(field.at(Vector2(700, 320), 0.0).y, -25.0, 1e-4, "centre, mid-column")
	check_near(field.at(Vector2(760, 320), 0.0).y, -25.0 * exp(-1.0), 1e-4, "x_c + sigma")
	check_near(field.at(Vector2(640, 320), 0.0).y, -25.0 * exp(-1.0), 1e-4, "x_c - sigma")
	check_near(field.at(Vector2(700, 60), 0.0).y, 0.0, 0.0, "above top")
	check_near(field.at(Vector2(700, 580), 0.0).y, 0.0, 0.0, "below bottom")
	check_near(field.at(Vector2(700, 100), 0.0).y, -25.0 * 0.5, 1e-4, "halfway up the ramp")
	check_near(field.at(Vector2(700, 320), 0.0).x, 0.0, 0.0, "thermal is vertical only")


func test_gust() -> void:
	var def := LevelDef.WindDef.new()
	def.gusts = [_gust(8.0, 4.0, 30.0, -6.0)]
	var field := _field(def)
	check_vec_near(field.at(Vector2(300, 300), 10.0), Vector2(30.0, -6.0), 1e-4, "midpoint")
	check_vec_near(field.at(Vector2(300, 300), 8.0), Vector2.ZERO, 1e-4, "start")
	check_vec_near(field.at(Vector2(300, 300), 12.0), Vector2.ZERO, 1e-4, "end")
	check_vec_near(field.at(Vector2(300, 300), 7.9), Vector2.ZERO, 0.0, "before")
	check_vec_near(field.at(Vector2(300, 300), 12.1), Vector2.ZERO, 0.0, "after")


func test_generated_gusts() -> void:
	var spec := {"seed": 11, "count": 3, "t_min": 6, "t_max": 30, "min_gap": 3,
		"dur": [3, 5], "u": [-25, 25], "v": [-6, 6]}
	var errors := PackedStringArray()
	var a := GustSchedule.generate(spec, errors)
	var b := GustSchedule.generate(spec, errors)
	check(errors.is_empty(), "no errors")
	check_eq(a.size(), 3, "gust count")
	for i in a.size():
		check_eq(a[i].t0, b[i].t0, "same seed, same t0")
		check_eq(a[i].u, b[i].u, "same seed, same u")
		check(a[i].t0 >= 6.0 and a[i].t0 <= 30.0, "t0 in range")
		if i > 0:
			check(a[i].t0 - a[i - 1].t0 >= 3.0, "min_gap respected")
	spec["count"] = 40
	var impossible := PackedStringArray()
	GustSchedule.generate(spec, impossible)
	check(not impossible.is_empty(), "an unplaceable schedule reports an error")

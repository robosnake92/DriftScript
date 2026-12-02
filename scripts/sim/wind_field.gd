class_name WindField extends RefCounted

const LUT_MAX_Y := 720

var base: Vector2
var thermals: Array[LevelDef.ThermalDef]
var gusts: Array[LevelDef.GustDef]
var shear_y := PackedFloat32Array()
var shear_u := PackedFloat32Array()
var thermal_ramp: float

# Shear speed at every integer y, so a lookup per particle replaces the knot search.
var _shear_lut := PackedFloat32Array()


func _init(def: LevelDef.WindDef, balance: Balance) -> void:
	base = def.base
	thermals = def.thermals
	gusts = def.gusts
	thermal_ramp = balance.thermal_ramp
	for knot in def.shear:
		shear_y.append(knot.x)
		shear_u.append(knot.y)
	if not shear_y.is_empty():
		_shear_lut.resize(LUT_MAX_Y + 1)
		for y in LUT_MAX_Y + 1:
			_shear_lut[y] = _shear_exact(float(y))


func has_shear() -> bool:
	return not shear_y.is_empty()


func at(p: Vector2, t: float) -> Vector2:
	return spatial(p, gust_at(t))


# One midpoint RK2 step of a single point from t to t + dt; dt may be negative.
func advect_point(p: Vector2, t: float, dt: float) -> Vector2:
	var half := dt * 0.5
	var k1 := spatial(p, gust_at(t))
	return p + spatial(p + k1 * half, gust_at(t + half)) * dt


func gust_at(t: float) -> Vector2:
	var g := Vector2.ZERO
	for gust in gusts:
		var s := t - gust.t0
		if s >= 0.0 and s <= gust.dur:
			var k := sin(PI * s / gust.dur)
			g += Vector2(gust.u, gust.v) * (k * k)
	return g


# Everything except the gust, which the caller supplies so a batch of particles shares one
# gust evaluation per time.
func spatial(p: Vector2, gust: Vector2) -> Vector2:
	var w := base + gust
	if not _shear_lut.is_empty():
		w.x += shear_at(p.y)
	for th in thermals:
		var dx := p.x - th.x
		if absf(dx) > 3.0 * th.sigma:
			continue
		var y := p.y
		if y <= th.top or y >= th.bottom:
			continue
		var d := dx / th.sigma
		var f := minf(1.0, minf((y - th.top) / thermal_ramp, (th.bottom - y) / thermal_ramp))
		w.y -= th.lift * exp(-d * d) * f
	return w


func shear_at(y: float) -> float:
	if y < 0.0 or y > LUT_MAX_Y:
		return _shear_exact(y)
	var i := int(y)
	if i >= LUT_MAX_Y:
		return _shear_lut[LUT_MAX_Y]
	return lerpf(_shear_lut[i], _shear_lut[i + 1], y - i)


func _shear_exact(y: float) -> float:
	var n := shear_y.size()
	if n == 0:
		return 0.0
	if y <= shear_y[0]:
		return shear_u[0]
	if y >= shear_y[n - 1]:
		return shear_u[n - 1]
	for i in n - 1:
		if y <= shear_y[i + 1]:
			var f := (y - shear_y[i]) / (shear_y[i + 1] - shear_y[i])
			f = f * f * (3.0 - 2.0 * f)
			return lerpf(shear_u[i], shear_u[i + 1], f)
	return shear_u[n - 1]

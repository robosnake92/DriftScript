class_name Forecast extends RefCounted


# Where a particle released at `p` at time t0 sits at t1: classic RK4 in steps of `dt`,
# the last one shortened to land on t1.
static func point(wind: WindField, p: Vector2, t0: float, t1: float, dt: float) -> Vector2:
	var t := t0
	var pos := p
	while t < t1 - 1e-9:
		var h := minf(dt, t1 - t)
		var k1 := wind.at(pos, t)
		var k2 := wind.at(pos + k1 * (h * 0.5), t + h * 0.5)
		var k3 := wind.at(pos + k2 * (h * 0.5), t + h * 0.5)
		var k4 := wind.at(pos + k3 * h, t + h)
		pos += (k1 + k2 * 2.0 + k3 * 2.0 + k4) * (h / 6.0)
		t += h
	return pos

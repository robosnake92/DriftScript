class_name SmokeField extends RefCounted

var positions := PackedVector2Array()
var emit_times := PackedFloat32Array()
var max_particles: int


func _init(max_count: int) -> void:
	max_particles = max_count


func count() -> int:
	return positions.size()


func emit(p: Vector2, t: float) -> bool:
	if positions.size() >= max_particles:
		return false
	positions.append(p)
	emit_times.append(t)
	return true


# Midpoint RK2 over every particle from time t to t + dt.
func advect(wind: WindField, t: float, dt: float) -> void:
	var g0 := wind.gust_at(t)
	var g1 := wind.gust_at(t + dt * 0.5)
	var half := dt * 0.5
	for i in positions.size():
		var p := positions[i]
		var k1 := wind.spatial(p, g0)
		var k2 := wind.spatial(p + k1 * half, g1)
		positions[i] = p + k2 * dt


func radius(index: int, now: float, balance: Balance) -> float:
	return balance.smoke_r0 + balance.smoke_growth * (now - emit_times[index])

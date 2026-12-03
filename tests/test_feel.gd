extends TestCase

const DT := 1.0 / 30.0

var _balance := Balance.load_default()


func test_plane_faces_a_cursor_at_ninety_degrees_within_a_fifth_of_a_second() -> void:
	var plane := PlaneState.new(Vector2(400, 300), 0.0)
	var cursor := Vector2(400, 600)
	for i in 6:
		plane.step(cursor, DT, _balance)
	var off := absf(angle_difference(plane.heading, (cursor - plane.pos).angle()))
	check(off < deg_to_rad(5.0), "6 ticks later the plane is %.1f degrees off the cursor" % rad_to_deg(off))


func test_plane_follows_a_square_cursor_within_twelve_pixels() -> void:
	var side := 120.0
	var corners := PackedVector2Array([Vector2(300, 200), Vector2(420, 200), Vector2(420, 320),
		Vector2(300, 320), Vector2(300, 200)])
	var plane := PlaneState.new(corners[0], 0.0)
	var lead := 6.0 * _balance.plane_speed * DT
	var worst := 0.0
	var ticks := int(4.0 * side / (_balance.plane_speed * DT)) * 2
	for i in ticks:
		var travelled := fposmod((i + 1) * _balance.plane_speed * DT + lead, 4.0 * side)
		plane.step(_square_point(corners, travelled), DT, _balance)
		if i > 30:
			worst = maxf(worst, _distance_to_path(corners, plane.pos))
	check(worst <= 12.0, "worst deviation from the square %.1f px" % worst)


func test_forecast_marker_updates_at_ten_hertz() -> void:
	var level := LevelLoader.load_level("lvl_00_calm", _balance).level
	var sim := FlightSim.new(level, _balance)
	var view := ForecastView.new()
	for i in 30:
		sim.step(SimInput.make(Vector2(600, 300), false))
		view.on_tick(sim, false)
	check(view.update_count >= 10, "%d marker updates in one second" % view.update_count)
	view.free()


static func _square_point(corners: PackedVector2Array, travelled: float) -> Vector2:
	var remaining := travelled
	for i in range(1, corners.size()):
		var length := corners[i - 1].distance_to(corners[i])
		if remaining <= length:
			return corners[i - 1].lerp(corners[i], remaining / length)
		remaining -= length
	return corners[0]


static func _distance_to_path(corners: PackedVector2Array, p: Vector2) -> float:
	var best := INF
	for i in range(1, corners.size()):
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, corners[i - 1], corners[i])))
	return best

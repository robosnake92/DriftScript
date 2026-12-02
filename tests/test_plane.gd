extends TestCase

var _balance := Balance.load_default()
const DT := 1.0 / 30.0


func test_straight_flight_distance() -> void:
	var plane := PlaneState.new(Vector2(60, 300), 0.0)
	for i in 30:
		plane.step(Vector2(10000, 300), DT, _balance)
	check_near(plane.pos.x - 60.0, 100.0, 0.01, "1 s of flight")
	check_near(plane.pos.y, 300.0, 0.01, "no sideways drift")


func test_reversal_takes_ten_ticks() -> void:
	var plane := PlaneState.new(Vector2(600, 300), 0.0)
	var target := Vector2(-100000, 300)
	var ticks := 0
	while absf(angle_difference(plane.heading, PI)) > 0.01 and ticks < 100:
		plane.step(target, DT, _balance)
		ticks += 1
	check_near(float(ticks), 10.0, 1.0, "180 degree reversal in ticks")


func test_deadzone_holds_heading() -> void:
	var plane := PlaneState.new(Vector2(600, 300), 0.5)
	plane.step(plane.pos + Vector2(0, 5), DT, _balance)
	check_eq(plane.heading, 0.5, "heading inside the deadzone")
	plane.step(plane.pos + Vector2(0, 7), DT, _balance)
	check(plane.heading != 0.5, "heading turns outside the deadzone")


func test_airspace_edge_slides() -> void:
	var area := _balance.airspace
	var plane := PlaneState.new(Vector2(area.end.x - 5.0, 300), 0.0)
	var target := Vector2(100000, 100000)
	var last_y := plane.pos.y
	var inside := true
	var slid := true
	for i in 90:
		plane.step(target, DT, _balance)
		inside = inside and plane.pos.x >= area.position.x and plane.pos.x <= area.end.x
		inside = inside and plane.pos.y >= area.position.y and plane.pos.y <= area.end.y
		if i > 20:
			slid = slid and plane.pos.y > last_y and plane.pos.x == area.end.x
		last_y = plane.pos.y
	check(inside, "plane stays inside the airspace")
	check(slid, "plane slides along the edge")
	for i in 400:
		plane.step(target, DT, _balance)
	check_near(plane.pos.y, area.end.y, 0.0, "plane stops in the corner")

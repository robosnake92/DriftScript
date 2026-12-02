class_name PlaneState extends RefCounted

var pos: Vector2
var heading: float


func _init(start: Vector2 = Vector2.ZERO, heading_rad: float = 0.0) -> void:
	pos = start
	heading = heading_rad


func step(cursor: Vector2, dt: float, balance: Balance) -> void:
	var to_cursor := cursor - pos
	if to_cursor.length() > balance.cursor_deadzone:
		var diff := angle_difference(heading, to_cursor.angle())
		var max_turn := deg_to_rad(balance.turn_rate_deg) * dt
		heading = wrapf(heading + clampf(diff, -max_turn, max_turn), -PI, PI)
	var moved := pos + Vector2.from_angle(heading) * (balance.plane_speed * dt)
	var area := balance.airspace
	pos = Vector2(
		clampf(moved.x, area.position.x, area.end.x),
		clampf(moved.y, area.position.y, area.end.y))


func copy() -> PlaneState:
	return PlaneState.new(pos, heading)

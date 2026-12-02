class_name NullBot extends Bot

var _start: Vector2


func _init(start: Vector2) -> void:
	_start = start


func input_for(_sim: FlightSim) -> SimInput:
	return SimInput.make(_start, false)

class_name Bot extends RefCounted


func input_for(_sim: FlightSim) -> SimInput:
	return SimInput.new()


func plan_late() -> bool:
	return false

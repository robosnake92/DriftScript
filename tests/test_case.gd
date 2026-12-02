class_name TestCase extends RefCounted

var failures := PackedStringArray()
var checks := 0


func check(condition: bool, message: String = "check failed") -> void:
	checks += 1
	if not condition:
		failures.append(message)


func check_eq(actual: Variant, expected: Variant, message: String = "") -> void:
	checks += 1
	if typeof(actual) != typeof(expected) or actual != expected:
		failures.append("%s: expected %s, got %s" % [message, expected, actual])


func check_near(actual: float, expected: float, tolerance: float, message: String = "") -> void:
	checks += 1
	if absf(actual - expected) > tolerance or is_nan(actual):
		failures.append("%s: expected %s ± %s, got %s" % [message, expected, tolerance, actual])


func check_vec_near(actual: Vector2, expected: Vector2, tolerance: float, message: String = "") -> void:
	checks += 1
	if actual.distance_to(expected) > tolerance or is_nan(actual.x) or is_nan(actual.y):
		failures.append("%s: expected %s ± %s, got %s" % [message, expected, tolerance, actual])

class_name SimInput extends RefCounted

var cursor: Vector2 = Vector2.ZERO
var smoke: bool = false
var lens: bool = false
var undo: bool = false


static func make(cursor_pos: Vector2, smoke_on: bool = false) -> SimInput:
	var input := SimInput.new()
	input.cursor = cursor_pos
	input.smoke = smoke_on
	return input

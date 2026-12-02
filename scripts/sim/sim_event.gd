class_name SimEvent extends RefCounted

enum Kind { STROKE_START, STROKE_END, REVEAL_MOMENT, FINISHED, UNDO }

var kind: Kind
var tick: int


func _init(event_kind: Kind, event_tick: int) -> void:
	kind = event_kind
	tick = event_tick

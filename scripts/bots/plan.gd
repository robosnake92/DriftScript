class_name Plan extends RefCounted

# Cursor target and smoke flag per tick. Smoke at tick m means the particle emitted at tick m.
var cursor := PackedVector2Array()
var smoke := PackedByteArray()
var last_smoke_tick: int = -1
var late: bool = false
var out_of_airspace: bool = false
var airspace: Rect2


func _init(tick_count: int, start: Vector2, area: Rect2) -> void:
	cursor.resize(tick_count)
	cursor.fill(start)
	smoke.resize(tick_count)
	airspace = area


func size() -> int:
	return cursor.size()


func put(tick: int, pos: Vector2, smoke_on: bool) -> void:
	if tick < 0 or tick >= cursor.size():
		return
	cursor[tick] = pos
	smoke[tick] = 1 if smoke_on else 0
	if smoke_on:
		last_smoke_tick = maxi(last_smoke_tick, tick)
	if not airspace.has_point(pos):
		out_of_airspace = true


# Holds the last target after the final planned tick.
func finish(from_tick: int) -> void:
	for tick in range(from_tick + 1, cursor.size()):
		cursor[tick] = cursor[from_tick]

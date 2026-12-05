class_name Progress extends RefCounted

const SECTION := "progress"
const SCORE_SECTIONS := {
	Glyphs.Style.PRINT: "best_score",
	Glyphs.Style.CURSIVE: "best_score_cursive",
}

var order := PackedStringArray()
var best_stars: Dictionary = {}
# Best legibility (0-1) per lettering and level, over every finished attempt, passed or not.
# Stars are shared between letterings; scores are not.
var best_score: Dictionary = {Glyphs.Style.PRINT: {}, Glyphs.Style.CURSIVE: {}}


func _init(level_order: PackedStringArray = PackedStringArray()) -> void:
	order = level_order


static func default_order() -> PackedStringArray:
	var json := JSON.new()
	var out := PackedStringArray()
	if json.parse(FileAccess.get_file_as_string("res://data/level_order.json")) == OK:
		for id: String in json.data:
			out.append(id)
	return out


func stars(id: String) -> int:
	return int(best_stars.get(id, 0))


func has_score(id: String, style: Glyphs.Style = Glyphs.Style.PRINT) -> bool:
	return best_score[style].has(id)


# Best legibility in a lettering, or 0 when the level has no finished attempt in it.
func score(id: String, style: Glyphs.Style = Glyphs.Style.PRINT) -> float:
	return float(best_score[style].get(id, 0.0))


# Keeps the best result; ids outside the order are ignored. A negative legibility means the
# caller has no score to record.
func record(id: String, earned: int, legibility: float = -1.0,
		style: Glyphs.Style = Glyphs.Style.PRINT) -> void:
	if not order.has(id):
		return
	best_stars[id] = maxi(stars(id), clampi(earned, 0, 3))
	if legibility >= 0.0:
		best_score[style][id] = maxf(score(id, style), clampf(legibility, 0.0, 1.0))


func is_unlocked(id: String) -> bool:
	var index := order.find(id)
	if index < 0:
		return false
	return index == 0 or stars(order[index - 1]) >= 1


func next_level(id: String) -> String:
	var index := order.find(id)
	if index < 0 or index + 1 >= order.size():
		return ""
	return order[index + 1]


func game_complete() -> bool:
	for id in order:
		if stars(id) < 1:
			return false
	return not order.is_empty()


func total_stars() -> int:
	var total := 0
	for id in order:
		total += stars(id)
	return total


func started() -> bool:
	for id in order:
		if stars(id) > 0:
			return true
	return false


# First unlocked level not yet passed; empty once every level is passed.
func continue_level() -> String:
	for id in order:
		if stars(id) < 1:
			return id if is_unlocked(id) else ""
	return ""


func save(path: String) -> Error:
	var file := ConfigFile.new()
	for id in order:
		if stars(id) > 0:
			file.set_value(SECTION, id, stars(id))
		for style: Glyphs.Style in SCORE_SECTIONS:
			if has_score(id, style):
				file.set_value(SCORE_SECTIONS[style], id, score(id, style))
	return file.save(path)


func load_from(path: String) -> void:
	best_stars.clear()
	for style: Glyphs.Style in best_score:
		best_score[style].clear()
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return
	for id in order:
		record(id, int(file.get_value(SECTION, id, 0)))
		for style: Glyphs.Style in SCORE_SECTIONS:
			record(id, 0, float(file.get_value(SCORE_SECTIONS[style], id, -1.0)), style)

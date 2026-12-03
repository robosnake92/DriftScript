extends TestCase

const AUTHORED := 8
const SKIES := {
	1: "sky_morning", 2: "sky_morning", 3: "sky_noon", 4: "sky_noon",
	5: "sky_afternoon", 6: "sky_afternoon", 7: "sky_golden", 8: "sky_noon",
}

var _balance := Balance.load_default()


func _order() -> PackedStringArray:
	var json := JSON.new()
	json.parse(FileAccess.get_file_as_string("res://data/level_order.json"))
	return PackedStringArray(json.data)


func test_level_order_lists_fifteen_unique_ids() -> void:
	var order := _order()
	check_eq(order.size(), 15, "level count")
	var seen := {}
	for id in order:
		check(not seen.has(id), "%s listed once" % id)
		seen[id] = true
		check(id.begins_with("lvl_%02d_" % (order.find(id) + 1)), "%s is in position %d" % [id, order.find(id) + 1])


func test_authored_levels_satisfy_the_static_rules() -> void:
	var order := _order()
	var loaded := 0
	for id in order:
		if not FileAccess.file_exists(LevelLoader.LEVEL_DIR + id + ".json"):
			continue
		loaded += 1
		var r := LevelLoader.load_level(id, _balance)
		check(r.ok(), "%s errors: %s" % [id, r.errors])
		if r.level == null:
			continue
		check(Strings.frame(r.level.level_number()) != "", "%s has a framing line" % id)
		var number := int(r.level.level_number())
		if SKIES.has(number):
			check_eq(r.level.sky, SKIES[number], "%s sky" % id)
		var area := _balance.airspace
		check(area.has_point(r.level.start), "%s start is inside the airspace" % id)
	check(loaded >= AUTHORED, "at least %d levels are authored (found %d)" % [AUTHORED, loaded])

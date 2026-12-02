extends SceneTree

# Usage: godot --headless --audio-driver Dummy -s scripts/tools/bot_report.gd -- [--levels a,b] [--bots solver,naive]


func _initialize() -> void:
	var args := CliArgs.current()
	var balance := Balance.load_default()
	var levels := PackedStringArray()
	if args.has("levels"):
		levels = str(args["levels"]).split(",")
	else:
		for file in DirAccess.get_files_at("res://data/levels/"):
			if file.ends_with(".json") and not file.begins_with("lvl_00_calm") \
					and not file.begins_with("lvl_00_mixed"):
				levels.append(file.get_basename())
		levels.sort()
	var bots := PackedStringArray(BotRunner.BOT_IDS)
	if args.has("bots"):
		bots = str(args["bots"]).split(",")
	for level_id in levels:
		for bot_id in bots:
			var started := Time.get_ticks_msec()
			var r := BotRunner.run(level_id, bot_id, balance)
			if r.has("error"):
				print("%s %s ERROR %s" % [level_id, bot_id, r["error"]])
				continue
			print("%s %s L=%.2f %d★ t=%.1f late=%s out=%s plan_out=%s (%.1fs)" % [
				level_id, bot_id, r["legibility"], r["stars"], r["seconds"], r["late"],
				r["plane_out_of_airspace"], r["plan_out_of_airspace"],
				(Time.get_ticks_msec() - started) / 1000.0])
	quit()

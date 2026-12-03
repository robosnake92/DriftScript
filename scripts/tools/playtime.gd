extends SceneTree

# Usage: godot --headless --audio-driver Dummy -s scripts/tools/playtime.gd
# Plays the whole game once with the solver bot and prints one JSON object as the last line:
# {"bot_seconds": <sim seconds from take-off to the last moment>, "cleared": <bool>}.


func _initialize() -> void:
	var run := BotRunner.play_through(Progress.new(Progress.default_order()), "solver", Balance.load_default())
	print(JSON.stringify({"bot_seconds": snappedf(run["seconds"], 0.01), "cleared": run["cleared"]}))
	quit()

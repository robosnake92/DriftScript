extends Node

const DEFAULT_LEVEL := "lvl_00_calm"


func _ready() -> void:
	var args := CliArgs.current()
	GameFlow.start_level.call_deferred(str(args.get("level", DEFAULT_LEVEL)))

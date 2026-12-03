extends Node

const DEFAULT_FRAMES := 30

var _args: Dictionary = CliArgs.current()
var _frames := 0
var _target_frames := DEFAULT_FRAMES


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not _args.has("capture"):
		set_process(false)
		return
	_target_frames = int(_args.get("frames", DEFAULT_FRAMES))


func _process(_delta: float) -> void:
	_frames += 1
	if _frames < _target_frames:
		return
	set_process(false)
	var path := str(_args.get("out", "capture.png"))
	if path.is_relative_path():
		path = ProjectSettings.globalize_path("res://").path_join(path)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var err := get_viewport().get_texture().get_image().save_png(path)
	if err != OK:
		push_error("capture failed: %s" % error_string(err))
	get_tree().quit()

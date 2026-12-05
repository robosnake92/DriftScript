extends Node

const FLIGHT_SCENE := "res://scenes/flight.tscn"
const MAIN_SCENE := "res://scenes/main.tscn"
const SELECT_SCENE := "res://scenes/level_select.tscn"
const END_SCENE := "res://scenes/end_screen.tscn"
const PROGRESS_PATH := "user://progress.cfg"
const SETTINGS_PATH := "user://settings.cfg"
const SETTINGS_SECTION := "settings"

enum Screen { TITLE, SELECT, FLIGHT, END }

var balance: Balance = Balance.load_default()
var level_id: String = "lvl_01_sky"
var progress := Progress.new(Progress.default_order())
var master_volume_db: float = 0.0
var fullscreen: bool = false
var cursive: bool = false
# Navigation tests set this to record destinations in `navigation_log` instead of changing
# scenes, and to keep progress and settings off the disk.
var dry_run: bool = false
var navigation_log: Array[Screen] = []
var capture: bool = false

var _args := CliArgs.current()


func _ready() -> void:
	capture = _args.has("capture")
	if capture:
		set_cursive(_args.has("cursive"))
		var passed := int(_args.get("progress", 0))
		for i in mini(passed, progress.order.size()):
			progress.record(progress.order[i], 3, 0.9)
			progress.record(progress.order[i], 3, 0.84, Glyphs.Style.CURSIVE)
		return
	# Tests and tools run headless and must not depend on the player's saved settings.
	if DisplayServer.get_name() == "headless":
		return
	progress.load_from(PROGRESS_PATH)
	_load_settings()
	apply_settings()


func persists() -> bool:
	return not dry_run and not capture


func start_level(id: String) -> void:
	level_id = id
	_go(Screen.FLIGHT, FLIGHT_SCENE)


func go_title() -> void:
	_go(Screen.TITLE, MAIN_SCENE)


func go_select() -> void:
	_go(Screen.SELECT, SELECT_SCENE)


func go_end() -> void:
	_go(Screen.END, END_SCENE)


# Records the result of an attempt and saves it.
func record_result(id: String, stars: int, legibility: float, style: Glyphs.Style) -> void:
	progress.record(id, stars, legibility, style)
	if persists():
		progress.save(PROGRESS_PATH)


# The screen after Next: the following level, or the end screen after the last one.
func advance_from(id: String) -> void:
	var next := progress.next_level(id)
	if next == "":
		go_end()
	else:
		start_level(next)


func continue_game() -> void:
	var id := progress.continue_level()
	if id == "":
		go_select()
	else:
		start_level(id)


func set_master_volume(linear: float) -> void:
	master_volume_db = linear_to_db(linear) if linear > 0.0 else -80.0
	apply_settings()
	save_settings()


func set_fullscreen(on: bool) -> void:
	fullscreen = on
	apply_settings()
	save_settings()


func set_cursive(on: bool) -> void:
	cursive = on
	apply_settings()
	save_settings()


func apply_settings() -> void:
	Glyphs.style = Glyphs.Style.CURSIVE if cursive else Glyphs.Style.PRINT
	if dry_run or capture:
		return
	AudioServer.set_bus_volume_db(0, master_volume_db)
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)


func save_settings() -> void:
	if not persists():
		return
	var file := ConfigFile.new()
	file.set_value(SETTINGS_SECTION, "master_volume_db", master_volume_db)
	file.set_value(SETTINGS_SECTION, "fullscreen", fullscreen)
	file.set_value(SETTINGS_SECTION, "cursive", cursive)
	file.save(SETTINGS_PATH)


func _load_settings() -> void:
	var file := ConfigFile.new()
	if file.load(SETTINGS_PATH) != OK:
		return
	master_volume_db = float(file.get_value(SETTINGS_SECTION, "master_volume_db", 0.0))
	fullscreen = bool(file.get_value(SETTINGS_SECTION, "fullscreen", false))
	cursive = bool(file.get_value(SETTINGS_SECTION, "cursive", false))


func _go(screen: Screen, path: String) -> void:
	if dry_run:
		navigation_log.append(screen)
		return
	get_tree().change_scene_to_file(path)

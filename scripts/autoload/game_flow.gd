extends Node

const FLIGHT_SCENE := "res://scenes/flight.tscn"
const MAIN_SCENE := "res://scenes/main.tscn"

var balance: Balance = Balance.load_default()
var level_id: String = "lvl_00_calm"


func start_level(id: String) -> void:
	level_id = id
	get_tree().change_scene_to_file(FLIGHT_SCENE)


# Stands in for the level-select screen until the menus exist.
func leave_level() -> void:
	get_tree().change_scene_to_file(MAIN_SCENE)

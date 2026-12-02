extends Node

const FLIGHT_SCENE := "res://scenes/flight.tscn"

var balance: Balance = Balance.load_default()
var level_id: String = "lvl_00_calm"


func start_level(id: String) -> void:
	level_id = id
	get_tree().change_scene_to_file(FLIGHT_SCENE)

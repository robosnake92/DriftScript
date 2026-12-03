extends Node

const AUDIO_DIR := "res://assets/audio/"

var _players: Dictionary = {}


# Plays a catalog sound once if its file exists; silent otherwise.
func play(id: String) -> void:
	var path := AUDIO_DIR + id + ".wav"
	if not ResourceLoader.exists(path):
		return
	var player: AudioStreamPlayer = _players.get(id)
	if player == null:
		player = AudioStreamPlayer.new()
		player.stream = load(path)
		add_child(player)
		_players[id] = player
	player.play()


func _exit_tree() -> void:
	for player: AudioStreamPlayer in _players.values():
		player.stop()

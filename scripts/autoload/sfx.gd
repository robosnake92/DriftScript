extends Node

const AUDIO_DIR := "res://assets/audio/"
const BUS := &"SFX"

var _players: Dictionary = {}
var _loops: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_on_node_added)


# Plays a catalog sound once if its file exists; silent otherwise.
func play(id: String) -> void:
	var player := _player(id, false)
	if player != null:
		player.play()


# Starts or stops a catalog sound as a continuous loop.
func set_loop(id: String, on: bool) -> void:
	var player := _player(id, true)
	if player == null or player.playing == on:
		return
	if on:
		player.play()
	else:
		player.stop()


func stop_loops() -> void:
	for id: String in _loops:
		set_loop(id, false)


# Exposed for tests: the looping player for a catalog sound.
func loop_player(id: String) -> AudioStreamPlayer:
	return _player(id, true)


func _player(id: String, looping: bool) -> AudioStreamPlayer:
	var registry := _loops if looping else _players
	var player: AudioStreamPlayer = registry.get(id)
	if player != null:
		return player
	var path := AUDIO_DIR + id + ".wav"
	if not ResourceLoader.exists(path):
		return null
	var stream := load(path) as AudioStreamWAV
	if stream == null:
		return null
	if looping:
		stream = stream.duplicate() as AudioStreamWAV
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = int(round(stream.get_length() * stream.mix_rate))
	player = AudioStreamPlayer.new()
	player.stream = stream
	player.bus = BUS
	add_child(player)
	registry[id] = player
	return player


func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		var click := play.bind("sfx_ui_click")
		if not (node as BaseButton).pressed.is_connected(click):
			(node as BaseButton).pressed.connect(click)


func _exit_tree() -> void:
	for player: AudioStreamPlayer in _players.values():
		player.stop()
	for player: AudioStreamPlayer in _loops.values():
		player.stop()

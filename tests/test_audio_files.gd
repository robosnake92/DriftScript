extends TestCase

const RATE := 44100
const SOUNDS := {
	"sfx_engine_loop": [true, -24.0],
	"sfx_smoke_loop": [true, -30.0],
	"sfx_reveal_chime": [false, -20.0],
	"sfx_cheer": [false, -18.0],
	"sfx_applause_light": [false, -24.0],
	"sfx_murmur": [false, -28.0],
	"sfx_ui_click": [false, -22.0],
}


func test_every_catalog_sound_is_valid() -> void:
	for id: String in SOUNDS:
		var path := "res://assets/audio/%s.wav" % id
		var bytes := FileAccess.get_file_as_bytes(path)
		check(bytes.size() > 44, "%s exists" % id)
		if bytes.size() <= 44:
			continue
		check_eq(bytes.decode_u16(20), 1, "%s is PCM" % id)
		check_eq(bytes.decode_u16(22), 1, "%s is mono" % id)
		check_eq(bytes.decode_u32(24), RATE, "%s sample rate" % id)
		check_eq(bytes.decode_u16(34), 16, "%s bit depth" % id)
		var count := (bytes.size() - 44) / 2
		var peak := 0.0
		var energy := 0.0
		for i in count:
			var s := bytes.decode_s16(44 + i * 2) / 32768.0
			peak = maxf(peak, absf(s))
			energy += s * s
		var peak_db := 20.0 * log(peak) / log(10.0)
		var rms_db := 10.0 * log(energy / count) / log(10.0)
		check(peak_db <= -1.0, "%s peak %.2f dBFS" % [id, peak_db])
		check_near(rms_db, SOUNDS[id][1], 4.0, "%s rms" % id)
		if SOUNDS[id][0]:
			var first := bytes.decode_s16(44) / 32768.0
			var last := bytes.decode_s16(44 + (count - 1) * 2) / 32768.0
			check(absf(last - first) <= 0.02, "%s loop seam %.4f" % [id, absf(last - first)])


func test_loop_players_cover_the_whole_sound() -> void:
	for id: String in SOUNDS:
		if not SOUNDS[id][0]:
			continue
		var player: AudioStreamPlayer = Sfx.loop_player(id)
		check(player != null, "%s has a loop player" % id)
		if player == null:
			continue
		var stream := player.stream as AudioStreamWAV
		var samples := (FileAccess.get_file_as_bytes("res://assets/audio/%s.wav" % id).size() - 44) / 2
		check_eq(stream.loop_mode, AudioStreamWAV.LOOP_FORWARD, "%s loops forward" % id)
		check_eq(stream.loop_begin, 0, "%s loop begin" % id)
		check_eq(stream.loop_end, samples, "%s loop end" % id)

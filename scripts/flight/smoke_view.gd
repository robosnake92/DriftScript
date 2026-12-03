class_name SmokeView extends Node2D

const SMOKE_COLOR := Color("#FFF8EE")
const SHADOW_COLOR := Color(0x4A / 255.0, 0x5A / 255.0, 0x78 / 255.0, 0.22)
const SHADOW_OFFSET := Vector2(1.5, 2.0)
const DIAMETER_PER_RADIUS := 2.6
const FLOATS_PER_INSTANCE := 12
const TEXTURE_SIZE := 64
const STRAY_COLOR := Color("#F08A6C")
const OUTSIDE_ALPHA := 0.35

enum Tint { NORMAL, STRAY, OUTSIDE }

var _smoke_mm: MultiMesh
var _shadow_mm: MultiMesh
var _smoke_buffer := PackedFloat32Array()
var _shadow_buffer := PackedFloat32Array()
var _drawn_count := -1
var _drawn_tick := -1


func setup(max_particles: int) -> void:
	var tex := _make_texture()
	_shadow_mm = _make_multimesh(max_particles)
	_smoke_mm = _make_multimesh(max_particles)
	_smoke_buffer.resize(max_particles * FLOATS_PER_INSTANCE)
	_shadow_buffer.resize(max_particles * FLOATS_PER_INSTANCE)
	for mm in [_shadow_mm, _smoke_mm]:
		var node := MultiMeshInstance2D.new()
		node.multimesh = mm
		node.texture = tex
		add_child(node)


func refresh(sim: FlightSim) -> void:
	if sim.tick == _drawn_tick and sim.smoke.count() == _drawn_count:
		return
	_drawn_tick = sim.tick
	draw_snapshot(sim.smoke.positions, sim.smoke.emit_times, sim.time(), sim.balance)


# Draws a particle snapshot at time `now`. `tints` holds one Tint per particle, or is empty.
func draw_snapshot(positions: PackedVector2Array, times: PackedFloat32Array, now: float,
		bal: Balance, tints: PackedByteArray = PackedByteArray()) -> void:
	var n := positions.size()
	_drawn_count = n
	var fade_span := maxf(bal.smoke_fade_s, 0.001)
	for i in n:
		var age := now - times[i]
		var d := (bal.smoke_r0 + bal.smoke_growth * age) * DIAMETER_PER_RADIUS
		var alpha := lerpf(1.0, bal.smoke_alpha_min, clampf(age / fade_span, 0.0, 1.0))
		var color := SMOKE_COLOR
		var tint := tints[i] if not tints.is_empty() else Tint.NORMAL
		if tint == Tint.STRAY:
			color = STRAY_COLOR
		elif tint == Tint.OUTSIDE:
			alpha *= OUTSIDE_ALPHA
		var p := positions[i]
		var o := i * FLOATS_PER_INSTANCE
		_write_instance(_smoke_buffer, o, p, d, Color(color, alpha))
		_write_instance(_shadow_buffer, o, p + SHADOW_OFFSET, d, Color(SHADOW_COLOR, SHADOW_COLOR.a * alpha))
	_smoke_mm.buffer = _smoke_buffer
	_shadow_mm.buffer = _shadow_buffer
	_smoke_mm.visible_instance_count = n
	_shadow_mm.visible_instance_count = n


func clear() -> void:
	_drawn_tick = -1
	_drawn_count = -1
	_smoke_mm.visible_instance_count = 0
	_shadow_mm.visible_instance_count = 0


static func _write_instance(buf: PackedFloat32Array, o: int, p: Vector2, d: float, c: Color) -> void:
	buf[o] = d
	buf[o + 1] = 0.0
	buf[o + 2] = 0.0
	buf[o + 3] = p.x
	buf[o + 4] = 0.0
	buf[o + 5] = d
	buf[o + 6] = 0.0
	buf[o + 7] = p.y
	buf[o + 8] = c.r
	buf[o + 9] = c.g
	buf[o + 10] = c.b
	buf[o + 11] = c.a


static func _make_multimesh(count: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_colors = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	mm.mesh = quad
	mm.instance_count = count
	mm.visible_instance_count = 0
	return mm


static func _make_texture() -> ImageTexture:
	var img := Image.create(TEXTURE_SIZE, TEXTURE_SIZE, false, Image.FORMAT_RGBA8)
	var half := TEXTURE_SIZE * 0.5
	for y in TEXTURE_SIZE:
		for x in TEXTURE_SIZE:
			var d := Vector2(x + 0.5 - half, y + 0.5 - half).length() / half
			var a := pow(maxf(0.0, 1.0 - d * d), 2.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)

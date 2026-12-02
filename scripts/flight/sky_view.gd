class_name SkyView extends ColorRect

const SHADER := preload("res://shaders/sky_gradient.gdshader")


func setup(sky_id: String) -> void:
	size = Vector2(1280, 720)
	var colors := Skies.colors(sky_id)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("top_color", colors[0])
	mat.set_shader_parameter("mid_color", colors[1])
	mat.set_shader_parameter("horizon_color", colors[2])
	mat.set_shader_parameter("ground_color", colors[3])
	material = mat

shader_type canvas_item;

uniform vec4 top_color;
uniform vec4 mid_color;
uniform vec4 horizon_color;
uniform vec4 ground_color;

const float SKY_HEIGHT = 560.0;
const float HAZE_END = 600.0;
const float SCREEN_HEIGHT = 720.0;

void fragment() {
	float y = UV.y * SCREEN_HEIGHT;
	float half_sky = SKY_HEIGHT * 0.5;
	vec3 sky = y < half_sky
		? mix(top_color.rgb, mid_color.rgb, y / half_sky)
		: mix(mid_color.rgb, horizon_color.rgb, clamp((y - half_sky) / half_sky, 0.0, 1.0));
	COLOR = vec4(mix(sky, ground_color.rgb, smoothstep(SKY_HEIGHT, HAZE_END, y)), 1.0);
}

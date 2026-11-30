shader_type canvas_item;
// Jemná vineta – tmavšie rohy obrazu, pozornosť smeruje do stredu.
uniform float sila_vinety = 0.32;

void fragment() {
	vec2 uv = SCREEN_UV - 0.5;
	uv.x *= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float v = smoothstep(0.45, 1.05, length(uv * vec2(0.62, 1.0)) * 1.25);
	COLOR = vec4(0.0, 0.0, 0.0, v * sila_vinety);
}

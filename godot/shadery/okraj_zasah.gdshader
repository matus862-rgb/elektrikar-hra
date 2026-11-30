shader_type canvas_item;
// Červený okraj obrazovky pri zásahu prúdom, s jemným „elektrickým“ trasením.
uniform float sila = 0.0;
void fragment() {
	vec2 uv = SCREEN_UV - 0.5;
	uv.x *= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float d = length(uv * vec2(0.7, 1.0));
	float okraj = smoothstep(0.25, 0.75, d);
	float iskry = 0.75 + 0.25 * sin(TIME * 60.0 + d * 40.0);
	COLOR = vec4(0.85, 0.08, 0.05, okraj * sila * iskry);
}

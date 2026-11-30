shader_type spatial;
// Kaluž v pivnici: tmavá lesklá voda, do ktorej zo stropu kvapká –
// od miesta dopadu sa rozbiehajú krúžky. Okraj sa stráca do betónu.
uniform float kvapky = 1.0;
uniform float semienko = 0.0;
uniform vec2 stred1 = vec2(0.2, -0.15);
uniform vec2 stred2 = vec2(-0.3, 0.25);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float okraj = 1.0 - smoothstep(0.7, 1.0, r + 0.06 * sin(p.x * 7.0 + semienko) * cos(p.y * 5.0));
	vec2 v1 = p - stred1;
	float d1 = length(v1) + 0.001;
	float f1 = fract(TIME * 0.38 + semienko * 0.1);
	float w1 = sin((d1 - f1) * 50.0) * (1.0 - f1) * (1.0 - smoothstep(f1 - 0.06, f1 + 0.02, d1)) / (1.0 + d1 * 6.0);
	vec2 v2 = p - stred2;
	float d2 = length(v2) + 0.001;
	float f2 = fract(TIME * 0.29 + 0.5 + semienko * 0.07);
	float w2 = sin((d2 - f2) * 50.0) * (1.0 - f2) * (1.0 - smoothstep(f2 - 0.06, f2 + 0.02, d2)) / (1.0 + d2 * 6.0);
	vec2 n = (v1 / d1 * w1 + v2 / d2 * w2) * kvapky;
	ALBEDO = vec3(0.025, 0.03, 0.035);
	ROUGHNESS = mix(0.5, 0.02, okraj);
	SPECULAR = 0.9;
	NORMAL_MAP = vec3(clamp(n * 0.5 * okraj + 0.5, 0.0, 1.0), 1.0);
	ALPHA = okraj * 0.92;
}

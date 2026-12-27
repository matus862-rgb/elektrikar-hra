shader_type canvas_item;
// Vzhľad fotky: 0 skutočný, 1 teplý večer, 2 studená noc, 3 čiernobiely, 4 stará fotka, 5 film.
uniform sampler2D obraz : hint_screen_texture, repeat_disable, filter_linear;
uniform int vzhlad = 0;
uniform float jas = 0.0;      // v clonách

float nahoda(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec3 c = texture(obraz, SCREEN_UV).rgb;
	// jas pridáva svetlo ako dlhšia expozícia: svetlé miesta sa neprepália naraz, ale sa zaoblia
	c = 1.0 - pow(max(1.0 - c, vec3(0.0)), vec3(exp2(jas)));
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	vec2 uv = SCREEN_UV - 0.5;
	float okraj = smoothstep(0.35, 0.95, length(uv * vec2(1.25, 1.0)) * 1.25);
	float zrno = nahoda(floor(SCREEN_UV / SCREEN_PIXEL_SIZE)) - 0.5;
	if (vzhlad == 1) {
		c = mix(vec3(l), c, 1.12) * vec3(1.09, 1.0, 0.86);
	} else if (vzhlad == 2) {
		c = mix(vec3(l), c, 0.78) * vec3(0.88, 0.99, 1.16);
	} else if (vzhlad == 3) {
		float g = mix(l, smoothstep(0.0, 1.0, l), 0.35);
		c = vec3(g + zrno * 0.035 * (1.0 - g)) * (1.0 - okraj * 0.25);
	} else if (vzhlad == 4) {
		float g = 0.055 + l * 0.9;
		c = vec3(g * 1.08, g * 0.93, g * 0.70);
		c = (c + zrno * 0.06 * (1.0 - g)) * (1.0 - okraj * 0.5);
	} else if (vzhlad == 5) {
		c = mix(vec3(l), c, 0.92);
		c = mix(c, smoothstep(vec3(0.0), vec3(1.0), c), 0.22) * 1.06 + 0.006;
		c = mix(c * vec3(0.90, 1.02, 1.10), c * vec3(1.07, 1.0, 0.90), smoothstep(0.08, 0.6, l));
		c *= 1.0 - okraj * 0.3;
	}
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}

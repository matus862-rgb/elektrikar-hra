shader_type canvas_item;
// Stena za prístrojom na obrazovke zapájania: tá istá omietka, tehla alebo kameň ako v izbe,
// osvetlená čelovkou zhora. Ostáva tlmená, aby na nej vynikli žily a svorky.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nor : filter_linear_mipmap_anisotropic, repeat_enable, hint_normal;
uniform vec3 farba = vec3(1.0);
uniform float pomer = 1.4;
uniform float dlazdic = 0.62;
uniform vec2 svetlo = vec2(0.5, 0.3);
uniform float sila = 1.6;

void fragment() {
	vec2 q = UV * vec2(pomer, 1.0);
	vec2 p = q * dlazdic;
	vec3 a = texture(tex, p).rgb * farba;
	vec3 n = texture(nor, p).rgb * 2.0 - 1.0;
	n = normalize(vec3(n.x * 1.4, -n.y * 1.4, max(n.z, 0.2)));
	vec2 d = svetlo * vec2(pomer, 1.0) - q;
	vec3 l = normalize(vec3(d, 0.42));
	float osvit = max(dot(n, l), 0.0) / (1.0 + dot(d, d) * 5.5);
	vec3 c = a * (vec3(0.045, 0.05, 0.065) + vec3(1.0, 0.93, 0.82) * osvit * 0.62) * sila;
	COLOR = vec4(c, 1.0);
}

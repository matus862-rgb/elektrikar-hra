shader_type spatial;
// Kábel, ktorý hráč ťahá za sebou: rovná trubica (UV.x po dĺžke, UV.y dokola) sa prehne po krivke a–m–b priamo na karte.
// Sieť sa tak nemusí každú snímku stavať a posielať nanovo.
uniform vec4 farba : source_color = vec4(0.8, 0.8, 0.8, 1.0);
uniform vec3 a;
uniform vec3 m;
uniform vec3 b;
uniform float r = 0.016;

void vertex() {
	float t = UV.x;
	float u = UV.y * 6.28318530718;
	vec3 p = mix(mix(a, m, t), mix(m, b, t), t);
	vec3 smer = normalize(mix(m - a, b - m, t) + vec3(0.0, 0.00001, 0.0));
	// krivka visí vo zvislej rovine, jej kolmica je po celej dĺžke tá istá
	vec3 v = b - a;
	vec3 bok = length(v.xz) > 0.0001 ? normalize(vec3(v.z, 0.0, -v.x)) : vec3(1.0, 0.0, 0.0);
	vec3 n = cos(u) * cross(bok, smer) + sin(u) * bok;
	VERTEX = p + n * r;
	NORMAL = n;
}

void fragment() {
	ALBEDO = farba.rgb;
	ROUGHNESS = 0.5;
}

shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never;
// Sklo okna počas búrky: kvapky stekajú dolu a lámu pohľad na nočnú oblohu,
// medzi nimi je sklo jemne zarosené (rozmazané).

uniform sampler2D obraz : hint_screen_texture, filter_linear_mipmap;
uniform vec2 velkost = vec2(1.0, 1.0);   // rozmer skla v metroch
uniform float dazd = 1.0;               // 0 = suché sklo, 1 = lejak
uniform vec4 nadych : source_color = vec4(0.13, 0.19, 0.28, 1.0);

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 345.45));
	p += dot(p, p + 34.345);
	return fract(p.x * p.y);
}

// Jedna vrstva kvapiek: vráti posun (xy) na lom svetla a masku stopy (z).
vec3 vrstva(vec2 uv, float t) {
	vec2 bunka = vec2(6.0, 2.0);
	vec2 st = uv * bunka;
	st.y += t * 0.25;
	vec2 id = floor(st);
	vec2 f = fract(st) - 0.5;
	float n = h21(id);
	t += n * 6.2831;
	float w = uv.y * 10.0;
	float x = (n - 0.5) * 0.8 + sin(3.0 * w) * pow(abs(sin(w)), 6.0) * 0.45;
	float y = -sin(t + sin(t + sin(t) * 0.5)) * 0.45;
	y -= (f.x - x) * (f.x - x);
	vec2 dp = (f - vec2(x, y)) / bunka;
	float kvapka = 1.0 - smoothstep(0.03, 0.05, length(dp));
	// stopa malých kvapôčok nad veľkou kvapkou
	vec2 sp = (f - vec2(x, t * 0.25)) / bunka;
	sp.y = (fract(sp.y * 8.0) - 0.5) / 8.0;
	float stopa = 1.0 - smoothstep(0.01, 0.03, length(sp));
	float nad = smoothstep(-0.02, 0.02, dp.y);
	stopa *= nad * (1.0 - smoothstep(y, 0.5, f.y));
	float mokro = (1.0 - smoothstep(0.0, 0.08, abs(dp.x))) * nad * (1.0 - smoothstep(y, 0.5, f.y));
	return vec3(dp * kvapka + sp * stopa, mokro);
}

// Statické drobné kvapky po celom skle.
float drobne(vec2 uv, float t) {
	uv *= 40.0;
	vec2 id = floor(uv);
	uv = fract(uv) - 0.5;
	vec3 n = vec3(h21(id), h21(id + 7.1), h21(id + 3.3));
	vec2 p = (n.xy - 0.5) * 0.7;
	float d = length(uv - p);
	float zmiz = fract(t * 0.2 + n.z);
	return (1.0 - smoothstep(0.0, 0.3, d)) * fract(n.z * 10.0) * (1.0 - smoothstep(0.7, 1.0, zmiz)) * smoothstep(0.0, 0.1, zmiz);
}

void fragment() {
	float t = TIME * 0.6;
	vec2 uv = UV * velkost * 0.8;
	uv.y = -uv.y;
	vec3 a = vrstva(uv, t);
	vec3 b = vrstva(uv * 1.35 + 7.54, t);
	float s = drobne(uv * 0.5, t) * dazd;
	// pri ráme lom slabne – inak by kvapky „vytiahli“ do skla biely rám a stenu
	float pri_ram = smoothstep(0.0, 0.1, min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y)));
	vec2 posun = (a.xy + b.xy) * dazd * pri_ram;
	float mokro = clamp((a.z + b.z) * dazd + s * 2.0, 0.0, 1.0);
	// zarosené sklo: mimo kvapiek rozmazaný obraz
	// (len jemne – za oknom je výhľad do hĺbky, nesmie sa celý rozmazať)
	float rozmaz = mix(0.7, 0.0, mokro) * dazd;
	vec3 farba = textureLod(obraz, SCREEN_UV + posun * vec2(0.12, 0.2) + vec2(s) * 0.0012 * pri_ram, rozmaz).rgb;
	// kvapky zachytia trochu svetla
	farba += vec3(0.018, 0.022, 0.03) * mokro;
	ALBEDO = mix(farba, nadych.rgb, 0.1);
}

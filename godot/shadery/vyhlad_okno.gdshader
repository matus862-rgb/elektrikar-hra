shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// Pohľad z okna do hĺbky: obloha v nekonečne, vzdialené kopce, dedina, blízky plot so stromom
// a dážď. Každá vrstva leží v inej vzdialenosti za sklom, takže pri pohybe hráča sa posúva
// rôzne rýchlo (paralaxa) – ako skutočný výhľad, nie obrázok prilepený na skle.

uniform sampler2D obloha : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D kopce : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dedina : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D blizko : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float posun = 0.0;     // poloha okna pozdĺž steny (susedné okná nadväzujú)
uniform float blesk = 0.0;     // 0…1 – záblesk blesku rozžiari oblohu
uniform float dazd = 0.0;      // 0 = sucho, 1 = lejak (prúžky dažďa za sklom)
uniform float jas_vyhladu = 3.3;   // nočný výhľad je tmavý, po filmovom podaní farieb by zmizol

// jedna vrstva vo vzdialenosti hlbka [m]; textúra pokrýva sirka × vyska metrov,
// v0 = riadok textúry vo výške stredu okna
vec4 vrstva(sampler2D t, vec3 p, vec3 r, float hlbka, float sirka, float vyska, float v0) {
	float k = (-hlbka - p.z) / r.z;
	vec2 h = p.xy + r.xy * k;
	vec2 uv = vec2((h.x + posun * (1.0 + hlbka * 0.01)) / sirka, v0 - h.y / vyska);
	vec4 s = texture(t, vec2(uv.x, clamp(uv.y, 0.002, 0.998)));
	if (uv.y < 0.0) {
		s.a = 0.0;
	}
	// svietiace okná a lampy sa rozžiaria (žiara okolo nich)
	float e = smoothstep(0.3, 0.6, max(s.r, max(s.g, s.b)));
	s.rgb *= 1.0 + e * 3.5;
	// blesk jemne vykreslí obrysy
	s.rgb += vec3(0.012, 0.014, 0.02) * blesk;
	return s;
}

float h11(float x) {
	return fract(sin(x * 91.3458) * 47453.5453);
}

// prúžky dažďa v rovine hlbka [m] za sklom
float dazd_vrstva(vec3 p, vec3 r, float hlbka, float rychlost) {
	float k = (-hlbka - p.z) / r.z;
	vec2 h = p.xy + r.xy * k;
	vec2 q = vec2(h.x * 22.0 + h.y * 1.8, h.y * 0.9 + TIME * rychlost);
	float stl = floor(q.x);
	float n = h11(stl + hlbka * 13.0);
	float f = fract(q.x);
	float pas = smoothstep(0.38, 0.5, f) * (1.0 - smoothstep(0.5, 0.62, f));
	float dl = fract(q.y * 0.3 + n * 7.31);
	float kvapka = smoothstep(0.0, 0.08, dl) * (1.0 - smoothstep(0.08, 0.5, dl));
	return pas * kvapka * step(0.45, n);
}

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	mat4 inv = inverse(MODEL_MATRIX);
	vec3 p = (inv * vec4(wp, 1.0)).xyz;
	vec3 c = (inv * vec4(cam, 1.0)).xyz;
	vec3 r = normalize(p - c);
	r.z = min(r.z, -0.02);   // von z izby (lokálne -Z)

	// obloha podľa smeru pohľadu vo svete (všetky okná vidia tú istú oblohu a mesiac)
	vec3 rw = normalize(wp - cam);
	float az = atan(rw.x, -rw.z);
	float el = asin(clamp(rw.y, -1.0, 1.0));
	vec2 uvs = vec2(az / (2.0 * PI), (radians(80.0) - el) / radians(90.0));
	vec3 col = texture(obloha, vec2(uvs.x, clamp(uvs.y, 0.002, 0.998))).rgb;
	col *= 1.0 + blesk * 5.0;

	vec4 s = vrstva(kopce, p, r, 600.0, 2400.0, 600.0, 0.82);
	col = mix(col, s.rgb, s.a);
	s = vrstva(dedina, p, r, 90.0, 600.0, 150.0, 0.78);
	col = mix(col, s.rgb, s.a);
	if (dazd > 0.0) {
		col += vec3(0.42, 0.46, 0.55) * dazd_vrstva(p, r, 30.0, 6.0) * 0.05 * dazd * (1.0 + 8.0 * blesk);
	}
	s = vrstva(blizko, p, r, 14.0, 80.0, 20.0, 0.6);
	col = mix(col, s.rgb, s.a);
	if (dazd > 0.0) {
		float d1 = dazd_vrstva(p, r, 3.0, 8.0);
		float d2 = dazd_vrstva(p, r, 6.0, 7.0);
		col += vec3(0.45, 0.5, 0.6) * (d1 * 0.09 + d2 * 0.06) * dazd * (1.0 + 8.0 * blesk);
	}
	ALBEDO = col * jas_vyhladu;
}

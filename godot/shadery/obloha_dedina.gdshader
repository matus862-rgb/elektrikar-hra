shader_type sky;
// Obloha nad dedinou: podklad z panorámy (mesiac, oblaky, žiara pri obzore) a ostré hviezdy,
// ktoré sú vždy veľké len pár bodov obrazovky. Čas sa zámerne nepoužíva – odrazy by sa
// inak prepočítavali každú snímku.
uniform sampler2D panorama : filter_linear, source_color, hint_default_black;
uniform float sila = 1.0;
uniform float hviezdy_sila = 1.0;
uniform float bod = 0.0011;     // uhlová veľkosť jedného bodu obrazovky

float nahoda(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

vec3 hviezdy(vec3 d, float n, float prah) {
	vec3 a = abs(d);
	vec2 uv;
	float stena;
	if (a.x >= a.y && a.x >= a.z) { uv = d.yz / a.x; stena = d.x > 0.0 ? 1.0 : 2.0; }
	else if (a.y >= a.z) { uv = d.xz / a.y; stena = d.y > 0.0 ? 3.0 : 4.0; }
	else { uv = d.xy / a.z; stena = d.z > 0.0 ? 5.0 : 6.0; }
	vec2 q = uv * n;
	vec3 k = vec3(floor(q), stena * 17.0);
	float h = nahoda(k + 0.5);
	if (h < prah) {
		return vec3(0.0);
	}
	vec2 p = vec2(nahoda(k + 3.7), nahoda(k + 9.1)) * 0.7 + 0.15;
	float jas = pow(nahoda(k + 5.3), 5.0) * 0.95 + 0.09;
	float r = bod * n * mix(0.8, 1.7, jas);
	float v = exp(-pow(length(fract(q) - p) / max(r, 0.0001), 2.0) * 1.6);
	return mix(vec3(0.72, 0.82, 1.0), vec3(1.0, 0.86, 0.68), nahoda(k + 7.9)) * v * jas;
}

void sky() {
	vec2 uv = vec2(atan(EYEDIR.x, -EYEDIR.z), acos(EYEDIR.y)) / vec2(TAU, PI);
	if (!AT_CUBEMAP_PASS) {
		uv.y = min(uv.y, 0.492);      // pod obzorom je panoráma čierna; z výšky (režim fotenia) by medzi kopcami presvital čierny pás
	}
	vec3 c = texture(panorama, uv).rgb;
	if (!AT_CUBEMAP_PASS && EYEDIR.y > 0.0) {
		vec3 d = normalize(EYEDIR);
		vec3 h = hviezdy(d, 26.0, 0.74) + hviezdy(d, 61.0, 0.8) * 0.4 + hviezdy(d, 120.0, 0.8) * 0.16;
		// pri mesiaci a v opare nad obzorom hviezdy blednú
		float svetlo = max(c.r, max(c.g, c.b));
		c += h * 1.3 * hviezdy_sila * smoothstep(0.0, 0.25, d.y) * (1.0 - smoothstep(0.07, 0.3, svetlo));
	}
	COLOR = c * sila;
}

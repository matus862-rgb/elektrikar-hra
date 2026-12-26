shader_type spatial;
// Nočná obloha nad dvorom: ostré hviezdy (vždy veľké len pár bodov obrazovky), Mliečna dráha
// a slabá žiara svetiel dediny nad obzorom.
render_mode unshaded, cull_front, fog_disabled, shadows_disabled, depth_draw_never;

uniform float zosilnenie = 1.0;   // staršia grafika (OpenGL) má nižšiu expozíciu, obloha by v nej bola čierna
varying vec3 smer;

float nahoda(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float sum3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(nahoda(i), nahoda(i + vec3(1, 0, 0)), f.x), mix(nahoda(i + vec3(0, 1, 0)), nahoda(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(nahoda(i + vec3(0, 0, 1)), nahoda(i + vec3(1, 0, 1)), f.x), mix(nahoda(i + vec3(0, 1, 1)), nahoda(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

vec3 hviezdy(vec3 d, float n, float prah, float bod) {
	vec3 a = abs(d);
	vec2 uv;
	float stena;
	if (a.x >= a.y && a.x >= a.z) { uv = d.yz / a.x; stena = d.x > 0.0 ? 1.0 : 2.0; }
	else if (a.y >= a.z) { uv = d.xz / a.y; stena = d.y > 0.0 ? 3.0 : 4.0; }
	else { uv = d.xy / a.z; stena = d.z > 0.0 ? 5.0 : 6.0; }
	vec2 q = uv * n;
	vec2 c = floor(q);
	vec3 k = vec3(c, stena * 17.0);
	float h = nahoda(k + 0.5);
	if (h < prah) return vec3(0.0);
	vec2 p = vec2(nahoda(k + 3.7), nahoda(k + 9.1)) * 0.7 + 0.15;
	float jas = pow(nahoda(k + 5.3), 5.0) * 0.95 + 0.09;
	float r = bod * n * mix(0.8, 1.5, jas);           // veľkosť v bodoch obrazovky
	float v = exp(-pow(length(fract(q) - p) / max(r, 0.0001), 2.0) * 1.6);
	jas *= 0.82 + 0.18 * sin(TIME * (1.5 + 3.0 * h) + h * 60.0);
	vec3 f = mix(vec3(0.72, 0.82, 1.0), vec3(1.0, 0.86, 0.68), nahoda(k + 7.9));
	return f * v * jas;
}

void vertex() {
	smer = VERTEX;
}

void fragment() {
	vec3 d = normalize(smer);
	float bod = length(fwidth(d)) * 0.72;
	float v = max(d.y, 0.0);
	vec3 c = mix(vec3(0.030, 0.040, 0.068), vec3(0.0065, 0.0095, 0.022), pow(v, 0.42));
	c += vec3(0.055, 0.036, 0.018) * exp(-v * 11.0);
	// Mliečna dráha: pás naklonený cez oblohu, rozbitý prachovými mrakmi
	vec3 os = normalize(vec3(0.55, 0.42, -0.72));
	float vzd = dot(d, os);
	float pas = exp(-pow(vzd / 0.17, 2.0));
	float mrak = sum3(d * 5.0) * 0.55 + sum3(d * 11.0) * 0.3 + sum3(d * 23.0) * 0.15;
	float prach = smoothstep(0.42, 0.72, sum3(d * 8.0 + 4.0) * 0.6 + sum3(d * 17.0) * 0.4) * exp(-pow(vzd / 0.06, 2.0));
	float hor = smoothstep(0.02, 0.35, d.y);
	c += vec3(0.034, 0.038, 0.050) * pas * smoothstep(0.25, 0.8, mrak) * (1.0 - 0.75 * prach) * hor;
	vec3 h = hviezdy(d, 26.0, 0.62, bod) * 1.0 + hviezdy(d, 61.0, 0.66, bod) * 0.42 + hviezdy(d, 120.0, 0.72 - 0.35 * pas, bod) * 0.2;
	c += h * smoothstep(0.0, 0.22, d.y);
	ALBEDO = c * zosilnenie;
}

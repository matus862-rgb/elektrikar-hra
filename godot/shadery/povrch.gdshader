shader_type spatial;
// Povrch miestnosti (podlaha, steny, strop, trámy).
// Súradnice textúry sa berú zo sveta, takže sa vzor neopakuje rovnako na každej ploche
// a dá sa prekryť druhou, posunutou vzorkou. Pridáva tieň v kútoch, špinu pri podlahe,
// prach pri stenách, mapy na strope a vlhkosť – všetko bez slučiek, aby to zvládli aj slabé karty.

uniform sampler2D tex_diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_arm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sum : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 farba : source_color = vec4(1.0);
uniform float dlazdica = 2.0;
// 0 podlaha, 1 stena, 2 strop, 3 trám (vlákna pozdĺž osi z)
uniform int druh = 0;
uniform vec3 izba_min = vec3(-4.0, 0.0, -3.0);
uniform vec3 izba_max = vec3(4.0, 3.0, 3.0);
uniform float kut = 0.45;        // sila tieňa v kútoch
uniform float spina = 0.5;       // špina pri podlahe / prach pri stenách
uniform vec4 spina_farba : source_color = vec4(0.32, 0.27, 0.21, 1.0);
uniform float premena = 0.22;    // veľké svetlejšie a tmavšie fľaky
uniform float skvrny = 0.0;      // mapy od vody na strope
uniform float vlhkost = 0.0;     // vlhké spodky stien (pivnica)
uniform float prekryv = 0.5;
uniform float spary = 0.0;       // rezané škáry v betóne (každé 2 m)     // miešanie druhej vzorky proti opakovaniu

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 an = abs(wn);
	vec3 tw;
	vec3 bw;
	if (druh == 3) {
		// trám: vlákna dreva idú pozdĺž z
		if (an.x > an.y && an.x > an.z) { tw = vec3(0.0, 1.0, 0.0); bw = vec3(0.0, 0.0, 1.0); }
		else if (an.y > an.z) { tw = vec3(1.0, 0.0, 0.0); bw = vec3(0.0, 0.0, 1.0); }
		else { tw = vec3(1.0, 0.0, 0.0); bw = vec3(0.0, 1.0, 0.0); }
	} else {
		if (an.y > an.x && an.y > an.z) { tw = vec3(1.0, 0.0, 0.0); bw = vec3(0.0, 0.0, 1.0); }
		else if (an.z > an.x) { tw = vec3(1.0, 0.0, 0.0); bw = vec3(0.0, -1.0, 0.0); }
		else { tw = vec3(0.0, 0.0, 1.0); bw = vec3(0.0, -1.0, 0.0); }
	}
	mat3 inv = transpose(mat3(MODEL_MATRIX));
	TANGENT = normalize(inv * tw);
	BINORMAL = normalize(inv * bw);
}

void fragment() {
	vec3 an = abs(wn);
	vec2 uv;
	if (druh == 3) {
		if (an.x > an.y && an.x > an.z) uv = wp.yz;
		else if (an.y > an.z) uv = wp.xz;
		else uv = wp.xy;
	} else {
		if (an.y > an.x && an.y > an.z) uv = wp.xz;
		else if (an.z > an.x) uv = vec2(wp.x, -wp.y);
		else uv = vec2(wp.z, -wp.y);
	}
	uv /= dlazdica;

	// veľký šum (fľaky) a jemný šum (špina)
	float n = texture(sum, uv * 0.13 + vec2(0.11, 0.37)).r;
	float n2 = texture(sum, uv * 1.7 + vec2(0.53, 0.19)).r;

	// dve vzorky textúry proti viditeľnému opakovaniu
	vec2 uv2 = uv * 0.71 + vec2(0.37, 0.61);
	float m = smoothstep(0.38, 0.62, n) * prekryv;
	vec3 alb = mix(texture(tex_diff, uv).rgb, texture(tex_diff, uv2).rgb, m);
	vec3 nor = mix(texture(tex_nor, uv).rgb, texture(tex_nor, uv2).rgb, m);
	vec3 arm = mix(texture(tex_arm, uv).rgb, texture(tex_arm, uv2).rgb, m);

	alb *= farba.rgb;
	alb *= 1.0 + (n - 0.5) * premena * 2.0;
	float drs = arm.g;

	// vzdialenosti od okrajov miestnosti
	vec3 d0 = max(wp - izba_min, vec3(0.0));
	vec3 d1 = max(izba_max - wp, vec3(0.0));
	float dx = min(d0.x, d1.x);
	float dz = min(d0.z, d1.z);
	float ao = 1.0;
	if (druh == 0) {
		float okraj = min(dx, dz);
		ao = mix(1.0 - kut * 0.8, 1.0, smoothstep(0.0, 0.35, okraj));
		// prach a nečistota popri stenách, vychodená stredná časť
		float prach = (1.0 - smoothstep(0.03, 0.45, okraj)) * spina * (0.55 + 0.45 * n2);
		alb = mix(alb, alb * 0.6 + spina_farba.rgb * 0.45, prach * 0.7);
		drs = mix(drs, 1.0, prach * 0.6);
		float stred = smoothstep(0.6, 1.6, okraj);
		drs *= mix(1.0, 0.82, stred);
		// fľaky od oleja – tmavé a lesklé
		float ol = texture(sum, uv * 0.6 + vec2(0.29, 0.71)).r;
		float olej = smoothstep(0.7, 0.75, ol) * skvrny;
		alb *= 1.0 - olej * 0.55;
		drs = mix(drs, 0.22, olej);
		// škáry v betóne
		vec2 sp = abs(fract(wp.xz * 0.5) - 0.5);
		float spara = (1.0 - smoothstep(0.0, 0.004, 0.5 - max(sp.x, sp.y))) * spary;
		alb *= 1.0 - spara * 0.6;
	} else if (druh == 1) {
		float bok = (an.z > an.x) ? dx : dz;
		ao *= mix(1.0 - kut, 1.0, smoothstep(0.0, 0.32, d0.y));
		ao *= mix(1.0 - kut * 0.75, 1.0, smoothstep(0.0, 0.28, d1.y));
		ao *= mix(1.0 - kut * 0.7, 1.0, smoothstep(0.0, 0.3, bok));
		// odreniny a špina v spodnej časti steny
		float dole = (1.0 - smoothstep(0.05, 0.55, d0.y)) * spina * (0.45 + 0.55 * n2);
		alb = mix(alb, spina_farba.rgb * 0.8, dole * 0.45);
		// zvislé stekance (veľmi jemné)
		float st = texture(sum, vec2(uv.x * 3.1, uv.y * 0.12) + vec2(0.71, 0.05)).r;
		alb *= 1.0 - smoothstep(0.58, 0.8, st) * 0.08 * spina;
		// vlhkosť pri podlahe – tmavšie a lesklejšie
		float vl = (1.0 - smoothstep(0.1, 0.9 + n * 0.5, d0.y)) * vlhkost;
		alb *= 1.0 - vl * 0.35;
		drs = mix(drs, 0.35, vl);
	} else if (druh == 2) {
		float okraj = min(dx, dz);
		ao = mix(1.0 - kut * 0.8, 1.0, smoothstep(0.0, 0.4, okraj));
		// mapy od zatečenej vody: tmavší okraj, svetlejší stred
		float sk = texture(sum, uv * 0.22 + vec2(0.83, 0.27)).r;
		float lem = smoothstep(0.66, 0.69, sk) * (1.0 - smoothstep(0.7, 0.75, sk));
		float vnutro = smoothstep(0.69, 0.74, sk);
		alb = mix(alb, alb * vec3(0.8, 0.72, 0.6), (lem * 0.7 + vnutro * 0.2) * skvrny);
		// jemné začadenie okolo stredu (od svietidla)
		float c = length(wp.xz - (izba_min.xz + izba_max.xz) * 0.5);
		alb *= mix(0.95, 1.0, smoothstep(0.3, 1.8, c));
	} else {
		// trám: tmavšie fľaky a sadze
		alb *= mix(0.6, 1.08, n2) * mix(0.85, 1.0, n);
		drs = clamp(drs + 0.1, 0.0, 1.0);
	}

	ALBEDO = alb * mix(1.0, ao, 0.75);
	NORMAL_MAP = nor;
	ROUGHNESS = drs;
	AO = arm.r * ao;
	AO_LIGHT_AFFECT = 0.25;
}

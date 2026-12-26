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
uniform vec2 mierka_uv = vec2(1.0);
uniform float odlesk = 0.5;  // zrkadlový odlesk (tráva a seno takmer žiadny, inak proti mesiacu zbelejú)
uniform float lesk = 1.0;    // násobí drsnosť (olejový náter < 1)
uniform float trhliny = 0.0;  // vlasové praskliny v omietke
uniform float valcek = 0.0;   // vzor od maliarskeho valčeka (staré dedinské izby a kuchyne)
uniform vec4 valcek_farba : source_color = vec4(0.55, 0.3, 0.24, 1.0);
uniform float valcek_od = 0.0;   // vzor až od tejto výšky (pod ním je olejový náter)
// obklad (druh 4): glazované dlaždice so škárami a farebným pásom
uniform vec4 obklad_farba : source_color = vec4(0.93, 0.93, 0.9, 1.0);
uniform vec4 pas_farba : source_color = vec4(0.22, 0.42, 0.5, 1.0);
uniform vec4 sparovka : source_color = vec4(0.62, 0.6, 0.56, 1.0);
uniform float pas_od = 1.4;
uniform float pas_do = 1.6;
uniform float vazba = 0.0;   // posun každého druhého radu (0.5 = metro obklad)
uniform float pestre = 0.0;  // pestrofarebné dlaždice (škôlka)
// drážky na káble: úsečky [a, b] v omietke; a.w = polovičná šírka, b.w = 1 keď je zasádrovaná
uniform int drazky_n = 0;
uniform vec4 drazky_a[96];
uniform vec4 drazky_b[96];
uniform float spary = 0.0;       // rezané škáry v betóne (každé 2 m)     // miešanie druhej vzorky proti opakovaniu

varying vec3 wp;
varying vec3 wn;
varying vec3 lp;
varying vec3 ln;
varying float posun;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 an = abs(wn);
	vec3 tw;
	vec3 bw;
	lp = VERTEX;
	ln = NORMAL;
	posun = MODEL_MATRIX[3].x * 0.37 + MODEL_MATRIX[3].z * 0.53 + MODEL_MATRIX[3].y * 0.11;
	if (druh == 3) {
		// trám: vlákna idú pozdĺž vlastnej osi z (súradnice telesa, nie sveta)
		vec3 la = abs(NORMAL);
		if (la.x > la.y && la.x > la.z) { TANGENT = vec3(0.0, 0.0, 1.0); BINORMAL = vec3(0.0, -1.0, 0.0); }
		else if (la.y > la.z) { TANGENT = vec3(0.0, 0.0, 1.0); BINORMAL = vec3(1.0, 0.0, 0.0); }
		else { TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, -1.0, 0.0); }
	} else {
		if (an.y > an.x && an.y > an.z) { tw = vec3(1.0, 0.0, 0.0); bw = vec3(0.0, 0.0, 1.0); }
		else if (an.z > an.x) { tw = vec3(1.0, 0.0, 0.0); bw = vec3(0.0, -1.0, 0.0); }
		else { tw = vec3(0.0, 0.0, 1.0); bw = vec3(0.0, -1.0, 0.0); }
	}
	if (druh != 3) {
		mat3 inv = transpose(mat3(MODEL_MATRIX));
		TANGENT = normalize(inv * tw);
		BINORMAL = normalize(inv * bw);
	}
}

void fragment() {
	vec3 an = abs(wn);
	vec2 uv;
	if (druh == 3) {
		vec3 la = abs(ln);
		if (la.x > la.y && la.x > la.z) uv = vec2(lp.z, -lp.y);
		else if (la.y > la.z) uv = vec2(lp.z, lp.x);
		else uv = vec2(lp.x, -lp.y);
		uv.x += posun;
		uv.y += posun * 0.3;
	} else {
		if (an.y > an.x && an.y > an.z) uv = wp.xz;
		else if (an.z > an.x) uv = vec2(wp.x, -wp.y);
		else uv = vec2(wp.z, -wp.y);
	}
	uv /= dlazdica;
	uv *= mierka_uv;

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

	if (valcek > 0.0 && druh == 1 && wp.y > valcek_od) {
		// ťahy valčeka: každý pás začína v inej výške, okraje pásov a vyschnutý valček sú slabšie
		vec2 w2 = (an.z > an.x) ? wp.xy : vec2(wp.z, wp.y);
		float sir = 0.2;
		float pas = floor(w2.x / sir);
		float hp = fract(sin(pas * 91.73 + 7.1) * 43758.5453);
		vec2 q = vec2(w2.x - pas * sir, w2.y + hp * 0.27);
		vec2 b = vec2(0.1, 0.135);
		float rad = floor(q.y / b.y);
		float qx = q.x + mod(rad, 2.0) * b.x * 0.5;
		vec2 f = vec2(fract(qx / b.x) - 0.5, fract(q.y / b.y) - 0.5) * b;
		float r = length(f);
		float uh = atan(f.y, f.x);
		float lup = 0.021 * (0.55 + 0.45 * abs(cos(2.0 * uh)));
		float kvet = 1.0 - smoothstep(lup - 0.0015, lup + 0.0015, r);
		float stred = 1.0 - smoothstep(0.0045, 0.006, r);
		vec2 fl = abs(f) - vec2(0.038, 0.052);
		float lis = 1.0 - smoothstep(0.0035, 0.005, length(fl * vec2(1.0, 1.6)));
		float sila = valcek * (0.7 + 0.3 * n2);
		sila *= 1.0 - 0.55 * smoothstep(0.55, 0.85, texture(sum, vec2(pas * 0.173, w2.y * 0.35)).r);
		sila *= smoothstep(0.0, 0.015, min(q.x, sir - q.x));
		sila *= smoothstep(valcek_od, valcek_od + 0.04, wp.y);
		vec3 vf = valcek_farba.rgb * (0.85 + 0.3 * n);
		alb = mix(alb, vf, max(kvet, lis * 0.8) * sila);
		alb = mix(alb, vf * 0.55, stred * sila);
	}

	if (druh == 4) {
		float rad = floor(uv.y);
		vec2 uvd = vec2(uv.x + vazba * mod(rad, 2.0), uv.y);
		vec2 c = floor(uvd);
		vec2 f = fract(uvd);
		float h = fract(sin(dot(c, vec2(12.9898, 78.233))) * 43758.5453);
		float e = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
		float g = 0.022;
		float sp = 1.0 - smoothstep(g * 0.6, g, e);
		bool pas = wp.y > pas_od && wp.y < pas_do;
		vec3 dl = pas ? pas_farba.rgb : obklad_farba.rgb;
		vec3 pf = 0.62 + 0.3 * cos(6.2832 * (h + vec3(0.0, 0.33, 0.67)));
		dl = mix(dl, pf, pestre * step(0.45, fract(h * 7.31)));
		dl *= 0.95 + 0.07 * h;
		// zaoblené hrany dlaždíc
		float sir = 0.08;
		float bx = (1.0 - smoothstep(g, g + sir, f.x)) - (1.0 - smoothstep(g, g + sir, 1.0 - f.x));
		float by = (1.0 - smoothstep(g, g + sir, f.y)) - (1.0 - smoothstep(g, g + sir, 1.0 - f.y));
		vec3 nn = vec3(-bx * 0.8, by * 0.8, 1.0);
		nn.xy += (nor.xy - 0.5) * 0.1;
		nn = normalize(nn);
		nor = mix(nn * 0.5 + 0.5, vec3(0.5, 0.5, 1.0), sp);
		alb = mix(dl, sparovka.rgb * (0.8 + 0.35 * n2), sp);
		drs = mix(0.06 + 0.06 * h, 0.85, sp);
		arm.r = mix(1.0, 0.65, sp);
	}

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
		// vlhké fľaky (pivnica)
		float vf = smoothstep(0.52, 0.62, texture(sum, uv * 0.3 + vec2(0.77, 0.13)).r) * vlhkost;
		vf = max(vf, (1.0 - smoothstep(0.0, 0.6, okraj)) * vlhkost * 0.8);
		alb *= 1.0 - vf * 0.35;
		drs = mix(drs, 0.3, vf * 0.8);
		// fľaky od oleja – tmavé a lesklé
		float ol = texture(sum, uv * 0.6 + vec2(0.29, 0.71)).r;
		float olej = smoothstep(0.7, 0.75, ol) * skvrny;
		alb *= 1.0 - olej * 0.55;
		drs = mix(drs, 0.22, olej);
		// škáry v betóne
		vec2 sp = abs(fract(wp.xz * 0.5) - 0.5);
		float spara = (1.0 - smoothstep(0.0, 0.004, 0.5 - max(sp.x, sp.y))) * spary;
		alb *= 1.0 - spara * 0.6;
	} else if (druh == 1 || druh == 4) {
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
		alb *= mix(0.78, 1.05, n2) * mix(0.88, 1.02, n);
		drs = clamp(drs + 0.1, 0.0, 1.0);
	}

	if (trhliny > 0.0 && (druh == 1 || druh == 2)) {
		// tenké kľukaté čiary tam, kde šum prechádza stredom; druhý šum ich obmedzí na pár miest
		float t1 = texture(sum, uv * 0.9 + vec2(0.17, 0.43)).r;
		float t2 = texture(sum, uv * 4.0 + vec2(0.61, 0.07)).r;
		float ciara = abs(t1 - 0.5 + (t2 - 0.5) * 0.08);
		float maska = smoothstep(0.5, 0.58, texture(sum, uv * 0.25 + vec2(0.4, 0.9)).r);
		float tr = (1.0 - smoothstep(0.0022, 0.006, ciara)) * maska * trhliny;
		alb *= 1.0 - tr * 0.35;
		nor = mix(nor, vec3(0.5, 0.5, 0.8), tr * 0.5);
	}
	if (drazky_n > 0 && (druh == 1 || druh == 2)) {
		// otvorená drážka je diera v omietke (za ňou je vysekaný žliabok s káblom),
		// zasádrovaná je pás čerstvej sadry s ťahmi hladidla
		float dmin = 10.0;
		float hw = 0.022;
		float zas = 0.0;
		for (int i = 0; i < drazky_n; i++) {
			vec3 a = drazky_a[i].xyz;
			vec3 ab = drazky_b[i].xyz - a;
			float t = clamp(dot(wp - a, ab) / max(dot(ab, ab), 1e-6), 0.0, 1.0);
			float d = length(wp - a - ab * t);
			if (d < dmin) {
				dmin = d;
				hw = drazky_a[i].w;
				zas = drazky_b[i].w;
			}
		}
		if (dmin < hw * 2.2) {
			vec2 pu = (an.y > an.x && an.y > an.z) ? wp.xz : ((an.z > an.x) ? wp.xy : wp.zy);
			float e1 = texture(sum, pu * 5.0 + vec2(0.31, 0.77)).r;
			float e2 = texture(sum, pu * 21.0 + vec2(0.13, 0.41)).r;
			float okr = hw * (0.82 + 0.3 * e1 + 0.18 * e2);
			if (zas < 0.5) {
				if (dmin < okr) {
					discard;
				}
				// odštiepnutá omietka a biely prach okolo okraja
				float lem = 1.0 - smoothstep(okr, okr + 0.01 + 0.012 * e2, dmin);
				alb = mix(alb, alb * vec3(0.8, 0.77, 0.73), lem * 0.75);
				alb = mix(alb, vec3(0.84, 0.83, 0.8), lem * 0.3 * smoothstep(0.45, 0.8, e2 * 0.6 + e1 * 0.4));
				drs = mix(drs, 1.0, lem);
				nor = mix(nor, vec3(0.5 + (e2 - 0.5) * 0.7, 0.5 + (e1 - 0.5) * 0.7, 0.75), lem * 0.75);
			} else {
				float sir = hw * 1.45 * (0.84 + 0.32 * e1);
				float sd = 1.0 - smoothstep(sir * 0.62, sir, dmin);
				float tah = texture(sum, pu * vec2(1.2, 7.0) + vec2(0.2, 0.6)).r;
				// sadra schne nerovnomerne: vlhké sivšie fľaky a ťahy hladidla
				float fl = smoothstep(0.35, 0.75, texture(sum, pu * 1.7 + vec2(0.57, 0.11)).r);
				vec3 sadra = mix(vec3(0.8, 0.795, 0.77), vec3(0.69, 0.685, 0.66), fl * 0.6) * (0.9 + 0.12 * tah);
				// tenký nános sadry rozotretý za okraj drážky
				float nanos = (1.0 - smoothstep(sir, sir * 1.5, dmin)) * smoothstep(0.4, 0.75, e2);
				alb = mix(alb, sadra, max(sd * 0.92, nanos * 0.35));
				drs = mix(drs, 0.96, sd);
				nor = mix(nor, vec3(0.5 + (tah - 0.5) * 0.18, 0.5 + (e2 - 0.5) * 0.06, 0.95), sd * 0.85);
				ao = mix(ao, 1.0, sd * 0.5);
			}
		}
	}
	drs *= lesk;
	ALBEDO = alb * mix(1.0, ao, 0.75);
	NORMAL_MAP = nor;
	SPECULAR = odlesk;
	ROUGHNESS = drs;
	AO = arm.r * ao;
	AO_LIGHT_AFFECT = 0.25;
}

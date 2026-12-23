shader_type canvas_item;
// Titulný obraz: noc v Lipovci priamo z hry. „svieti“ je dedina podľa postupu hráča, „tma“ tá istá bez prúdu –
// ich rozdiel je čisto elektrické svetlo, takže môže poblikávať bez toho, aby sa menil mesiac a obloha.
uniform sampler2D svieti : source_color, filter_linear;
uniform sampler2D tma : source_color, filter_linear;
uniform sampler2D hluk : filter_linear, repeat_enable;
uniform vec2 mierka = vec2(1.0);
uniform vec2 posun = vec2(0.0);
uniform float prud = 1.0;      // 1 = svetlá svietia, 0 = výpadok
uniform float citanie = 1.0;   // stmavenie vľavo pod textom
uniform float sirka = 0.5;     // kam až stmavenie siaha
uniform float zatmenie = 0.0;  // celkové stmavenie (výber kapitol, nápoveda…)
uniform float jas = 1.0;

void fragment() {
	vec2 uv = UV * mierka + posun;
	vec3 t = texture(tma, uv).rgb;
	vec3 s = texture(svieti, uv).rgb;
	// drobné kolísanie žiaroviek – každá časť dediny inak
	float k = texture(hluk, uv * 3.0 + vec2(TIME * 0.013, -TIME * 0.009)).r;
	vec3 c = t + (s - t) * prud * (0.94 + 0.12 * k);
	// blikanie hviezd: len drobné jasné body na oblohe
	float obloha = 1.0 - smoothstep(0.42, 0.56, uv.y);
	float jt = dot(t, vec3(0.333));
	float najv = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 sm = vec2(i < 2 ? (i == 0 ? 0.0032 : -0.0032) : 0.0, i < 2 ? 0.0 : (i == 2 ? 0.0056 : -0.0056));
		najv = max(najv, dot(texture(tma, uv + sm).rgb, vec3(0.333)));
	}
	// hviezda je svetlejšia než okolie na všetky strany a okolo nej je tma (nie hrana veže či drôt)
	float hv = max(0.0, jt - najv - 0.02) * obloha * step(najv, 0.36);
	float bl = texture(hluk, uv * 9.0 + vec2(TIME * 0.05, TIME * 0.031)).r;
	c *= 1.0 + hv * 6.0 * (bl - 0.45);
	// hmla, ktorá sa pomaly prevaľuje nad zemou
	float h1 = texture(hluk, vec2(uv.x * 0.8 + TIME * 0.0045, uv.y * 1.7)).r;
	float h2 = texture(hluk, vec2(uv.x * 1.5 - TIME * 0.0062, uv.y * 2.6 + 0.4)).r;
	float pas = smoothstep(0.42, 0.62, uv.y) * (1.0 - smoothstep(0.72, 0.98, uv.y));
	c += vec3(0.16, 0.18, 0.24) * smoothstep(0.42, 0.95, h1 * 0.6 + h2 * 0.5) * pas * 0.3;
	c *= jas;
	// text vľavo a kraje
	float l = 1.0 - smoothstep(0.0, sirka, UV.x);
	vec3 noc = vec3(0.012, 0.016, 0.034);
	c = mix(c, noc, l * 0.86 * citanie);
	float v = length((UV - 0.5) * vec2(1.05, 1.15));
	c *= 1.0 - 0.42 * smoothstep(0.42, 0.95, v);
	c = mix(c, noc, zatmenie);
	COLOR = vec4(c, 1.0);
}

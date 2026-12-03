shader_type spatial;
// Tkaný koberec: okrajové pásy, stredový medailón, rohové ornamenty, ošúchanie a vlas látky.
// Bez slučiek, aby to zvládli aj slabé grafické karty.

uniform vec4 zaklad : source_color = vec4(0.45, 0.09, 0.08, 1.0);
uniform vec4 okraj : source_color = vec4(0.12, 0.14, 0.26, 1.0);
uniform vec4 vzor : source_color = vec4(0.82, 0.68, 0.42, 1.0);
uniform vec2 velkost = vec2(2.0, 1.4);
uniform sampler2D sum : hint_default_white, filter_linear_mipmap, repeat_enable;

void fragment() {
	vec2 p = (UV - 0.5) * velkost;           // metre od stredu
	vec2 h = velkost * 0.5;
	vec2 d = h - abs(p);                      // vzdialenosť od okraja
	float od = min(d.x, d.y);
	vec3 c = zaklad.rgb;
	// okrajové pásy
	float pas = step(0.05, od) * (1.0 - step(0.2, od));
	c = mix(c, okraj.rgb, pas);
	float linka1 = step(0.035, od) * (1.0 - step(0.05, od));
	float linka2 = step(0.2, od) * (1.0 - step(0.22, od));
	c = mix(c, vzor.rgb, max(linka1, linka2));
	// cikcak v okrajovom páse
	float pozdlz = (d.x < d.y) ? p.y : p.x;
	float cik = abs(fract(pozdlz * 9.0) - 0.5) * 0.1 + 0.075;
	float zub = pas * (1.0 - smoothstep(0.0, 0.012, abs(od - 0.05 - cik)));
	c = mix(c, vzor.rgb, zub);
	// stredový medailón (kosoštvorec so zubatým okrajom)
	vec2 a = abs(p) / (h - 0.35);
	float kos = a.x + a.y;
	float medal = 1.0 - step(0.55, kos);
	c = mix(c, okraj.rgb, medal);
	float lem = step(0.5, kos) * (1.0 - step(0.55, kos));
	c = mix(c, vzor.rgb, lem);
	float jadro = 1.0 - step(0.22, kos);
	c = mix(c, zaklad.rgb * 1.2, jadro);
	float krizik = (1.0 - step(0.012, abs(p.x))) + (1.0 - step(0.012, abs(p.y)));
	c = mix(c, vzor.rgb, clamp(krizik, 0.0, 1.0) * jadro);
	// rohové štvrťkruhy vo vnútornom poli
	vec2 r = h - 0.22 - abs(p);
	float roh = 1.0 - smoothstep(0.17, 0.18, length(r));
	float roh2 = 1.0 - smoothstep(0.11, 0.12, length(r));
	float vnutri = step(0.22, od);
	c = mix(c, okraj.rgb, roh * vnutri);
	c = mix(c, vzor.rgb, roh2 * vnutri * 0.8);
	// vlas a ošúchanie (stred je vyšliapaný)
	float n = texture(sum, UV * velkost * 3.0).r;
	float jemny = texture(sum, UV * velkost * 22.0).r;
	float vysuch = smoothstep(0.4, 0.0, length(p / h)) * 0.25 + (n - 0.5) * 0.3;
	c *= 0.82 + 0.3 * jemny;
	c = mix(c, c * 0.75 + vec3(0.08, 0.07, 0.06), clamp(vysuch, 0.0, 1.0));
	ALBEDO = c;
	ROUGHNESS = 0.95;
	NORMAL_MAP = vec3(0.5 + (jemny - 0.5) * 0.4, 0.5, 1.0);
}

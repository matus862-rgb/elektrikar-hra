// Potlač a štítky na predmete v ruke (ako ruky.gdshader, ale s vystrihnutým priehľadným okolím): kreslia sa vždy pred scénou (neprechádzajú stenou),
// ale medzi sebou sa prekrývajú správne.
shader_type spatial;
render_mode cull_back, depth_draw_opaque;

uniform vec4 farba : source_color = vec4(1.0);
uniform sampler2D textura : source_color, filter_linear_mipmap, repeat_enable;
uniform bool ma_texturu = false;
uniform sampler2D normala : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool ma_normalu = false;
uniform float sila_normaly = 1.0;
uniform vec2 mierka = vec2(1.0);
uniform vec2 posun = vec2(0.0);   // výrez z atlasu (štítky, potlač)
uniform float drsnost = 0.8;
uniform float kovovost = 0.0;
uniform vec3 ziara = vec3(0.0);
uniform bool farby_vrcholov = false;   // realistická rukavica: dlaň, chrbát, manžeta vo farbách vrcholov

void vertex() {
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	// stlačenie hĺbky k blízkej rovine (obrátená hĺbka: blízko = w)
	POSITION.z = mix(POSITION.z, POSITION.w, 0.97);
}

void fragment() {
	// svetlo a tiene sa počítajú bližšie k čelovke (tá je na 0, 0.1, 0.16): pri stene je ruka za ňou a sčernela by
	LIGHT_VERTEX = mix(vec3(0.0, 0.1, 0.16), VERTEX, 0.4);
	vec2 uv = UV * mierka + posun;
	vec3 c = farba.rgb;
	if (ma_texturu) {
		vec4 t = texture(textura, uv);
		if (t.a < 0.45) { discard; }
		c *= t.rgb;
	}
	if (farby_vrcholov) { c *= COLOR.rgb; }
	ALBEDO = c;
	ROUGHNESS = drsnost;
	METALLIC = kovovost;
	EMISSION = ziara;
	if (ma_normalu) {
		NORMAL_MAP = texture(normala, uv).rgb;
		NORMAL_MAP_DEPTH = sila_normaly;
	}
}

shader_type spatial;
render_mode cull_disabled;
// Plášť kábla ako v pôvodnej hre: farba, potlač CYKY-J po dĺžke, lesk a postupné odvíjanie.
uniform vec4 farba : source_color = vec4(0.85, 0.85, 0.82, 1.0);
uniform sampler2D napis : source_color, filter_linear_mipmap, repeat_enable;
uniform float odkryte = 100000.0;

void fragment() {
	if (UV.x * 0.45 > odkryte) {
		discard;
	}
	vec3 t = texture(napis, UV).rgb;
	ALBEDO = farba.rgb * t;
	ROUGHNESS = 0.38;
	CLEARCOAT = 0.25;
	CLEARCOAT_ROUGHNESS = 0.5;
	// jemné pozdĺžne ryhy plášťa
	float r = sin(UV.y * 6.2831 * 18.0) * 0.5 + 0.5;
	NORMAL_MAP = vec3(0.5 + (r - 0.5) * 0.06, 0.5, 1.0);
}

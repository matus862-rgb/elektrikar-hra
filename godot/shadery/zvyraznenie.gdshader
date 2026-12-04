shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
// Mierený predmet: jemný žltý nádych a výraznejší okraj, pulzuje.
uniform vec4 farba : source_color = vec4(1.0, 0.8, 0.15, 1.0);
void vertex() {
	// trochu von z povrchu, aby žltý nádych neblikal o samotný predmet
	VERTEX += NORMAL * 0.0025;
}
void fragment() {
	float f = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
	float pulz = 0.75 + 0.25 * sin(TIME * 5.0);
	ALBEDO = farba.rgb;
	ALPHA = clamp((0.14 + f * 0.75) * pulz, 0.0, 0.85);
}

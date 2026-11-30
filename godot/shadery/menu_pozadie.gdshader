shader_type canvas_item;
// Pozadie menu: rozmazaná 3D scéna (ako „backdrop blur“ v pôvodnej hre),
// v strede stmavená viac a k okrajom menej.
uniform sampler2D obraz : hint_screen_texture, filter_linear_mipmap;
uniform float rozmaz = 3.2;

void fragment() {
	vec3 c = textureLod(obraz, SCREEN_UV, rozmaz).rgb;
	c += textureLod(obraz, SCREEN_UV + vec2(0.004, 0.0), rozmaz).rgb;
	c += textureLod(obraz, SCREEN_UV - vec2(0.004, 0.0), rozmaz).rgb;
	c += textureLod(obraz, SCREEN_UV + vec2(0.0, 0.006), rozmaz).rgb;
	c += textureLod(obraz, SCREEN_UV - vec2(0.0, 0.006), rozmaz).rgb;
	c /= 5.0;
	vec2 uv = SCREEN_UV - 0.5;
	float d = clamp(length(uv) * 1.4, 0.0, 1.0);
	float tma = mix(0.9, 0.55, d);
	COLOR = vec4(mix(c, vec3(10.0, 11.0, 14.0) / 255.0, tma), 1.0);
}

shader_type canvas_item;
// Pozadie menu: 3D scéna za menu (miestnosť v tme, cez ktorú prechádza lúč čelovky).
// Za tlačidlami v strede je rozmazaná a stmavená, aby sa dalo čítať; k okrajom je ostrejšia
// a svetlejšia, takže izba je naozaj vidieť (predtým ju takmer celú zakryla tma).
uniform sampler2D obraz : hint_screen_texture, filter_linear_mipmap;
uniform float rozmaz = 3.2;

void fragment() {
	vec2 uv = SCREEN_UV - 0.5;
	// vzdialenosť od stredného stĺpca s tlačidlami (širší ako vyšší)
	float d = clamp(length(uv * vec2(1.25, 0.9)) * 1.7, 0.0, 1.0);
	float lod = mix(rozmaz, 1.0, smoothstep(0.25, 0.85, d));
	vec2 k = vec2(0.004, 0.006) * mix(1.0, 0.35, d);
	vec3 c = textureLod(obraz, SCREEN_UV, lod).rgb;
	c += textureLod(obraz, SCREEN_UV + vec2(k.x, 0.0), lod).rgb;
	c += textureLod(obraz, SCREEN_UV - vec2(k.x, 0.0), lod).rgb;
	c += textureLod(obraz, SCREEN_UV + vec2(0.0, k.y), lod).rgb;
	c += textureLod(obraz, SCREEN_UV - vec2(0.0, k.y), lod).rgb;
	c /= 5.0;
	float tma = mix(0.78, 0.2, smoothstep(0.2, 0.95, d));
	COLOR = vec4(mix(c, vec3(10.0, 11.0, 14.0) / 255.0, tma), 1.0);
}

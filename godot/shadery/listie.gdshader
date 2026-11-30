shader_type spatial;
// Lístie: chumáč s hrboľatým obrysom (posun vrcholov šumom) a fotografickou textúrou listov.
uniform sampler2D tex_diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 farba : source_color = vec4(0.5, 0.66, 0.45, 1.0);
uniform float mierka = 1.4;
uniform float hrbole = 0.18;
varying vec3 wpos;
varying vec3 wnor;

float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float sum(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float n = sum(w * 2.3) * 0.65 + sum(w * 5.1) * 0.35;
	float vietor = sin(TIME * 1.3 + w.x * 0.7 + w.z * 0.5) * 0.015;
	VERTEX += NORMAL * ((n - 0.5) * 2.0 * hrbole + vietor);
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnor = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 bl = pow(abs(wnor), vec3(4.0));
	bl /= (bl.x + bl.y + bl.z);
	vec3 p = wpos * mierka;
	vec3 c = texture(tex_diff, p.zy).rgb * bl.x + texture(tex_diff, p.xz).rgb * bl.y + texture(tex_diff, p.xy).rgb * bl.z;
	vec3 nm = texture(tex_nor, p.zy).rgb * bl.x + texture(tex_nor, p.xz).rgb * bl.y + texture(tex_nor, p.xy).rgb * bl.z;
	float tien = mix(0.55, 1.0, smoothstep(-0.4, 0.8, wnor.y));
	ALBEDO = c * farba.rgb * tien;
	NORMAL_MAP = nm;
	NORMAL_MAP_DEPTH = 1.6;
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
	BACKLIGHT = vec3(0.12, 0.18, 0.08);
}

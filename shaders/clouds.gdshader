// The sea of cloud the isles stand in.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/air.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec3 pos;
float deep(vec2 p) {
	return textureLod(noise, p * 0.0032 + TIME * 0.0009, 0.0).r * 1.25 + textureLod(noise, p * 0.0105 - TIME * 0.0013, 0.0).g * 0.75;
}
void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	pos.y += (deep(pos.xz) - 1.0) * 17.0;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(pos, 1.0);
}
void fragment() {
	float e = 14.0;
	float a = deep(pos.xz), b = deep(pos.xz + vec2(e, 0.0)), c = deep(pos.xz + vec2(0.0, e));
	vec3 n = normalize(vec3((a - b) * 17.0 / e, 1.0, (a - c) * 17.0 / e));
	float v = smoothstep(0.15, 1.0, clamp(dot(n, SUN) * 1.1 + 0.08, 0.0, 1.0));
	vec3 col = mix(mix(vec3(0.70, 0.82, 0.97), vec3(1.05, 1.03, 1.01), v), mix(vec3(0.27, 0.34, 0.45), vec3(0.50, 0.57, 0.66), v), storm_now);
	vec3 d = pos - CAMERA_POSITION_WORLD;
	ALBEDO = mix(col, horizon(d), smoothstep(110.0, 560.0, length(d)));
}

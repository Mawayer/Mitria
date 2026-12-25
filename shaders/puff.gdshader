// Great round clouds between the isles: white on top, blue below, slate when the drummer comes.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
#include "res://shaders/air.gdshaderinc"
varying vec3 pos;
varying vec3 nrm;
void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 n = normalize(nrm);
	float v = dot(n, normalize(SUN + vec3(0.0, 0.35, 0.0)));
	float a = smoothstep(-0.25, 0.10, v) * 0.55 + smoothstep(0.22, 0.42, v) * 0.45;
	vec3 fair = mix(vec3(0.68, 0.80, 0.96), vec3(1.06, 1.04, 1.02), a);
	vec3 foul = mix(vec3(0.25, 0.32, 0.43), vec3(0.50, 0.57, 0.66), a);
	vec3 c = mix(fair, foul, storm_now);
	vec3 d = pos - CAMERA_POSITION_WORLD;
	ALBEDO = mix(c, horizon(d), smoothstep(90.0, 520.0, length(d)) * 0.62);
}

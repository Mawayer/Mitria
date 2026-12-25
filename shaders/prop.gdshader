// Things made by hand in code (houses, trunks, the drum, faces): coloured by their corners, lit in two soft steps.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/air.gdshaderinc"
uniform float thins = 0.0;
instance uniform vec4 glow : source_color, instance_index(0) = vec4(0.0);
instance uniform float flash : instance_index(1) = 0.0;
instance uniform float dissolve : instance_index(2) = 0.0;
instance uniform float veil : instance_index(3) = 0.0; // what the hero wears: too near the camera
varying vec3 pos;
varying vec3 nrm;
void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	if (thins > 0.5 && in_the_way(pos, CAMERA_POSITION_WORLD, FRAGCOORD.xy)) discard;
	if (dissolve > 0.0 && fract(sin(dot(floor(FRAGCOORD.xy / 2.0), vec2(12.98, 78.23))) * 43758.5) < dissolve) discard;
	if (veil > 0.0) {
		vec2 k = mod(floor(FRAGCOORD.xy), 4.0);
		if (fract((k.x * 4.0 + k.y * 7.0 + k.x * k.y * 3.0) / 16.0) < veil) discard;
	}
	vec3 n = normalize(nrm);
	vec3 see = normalize(CAMERA_POSITION_WORLD - pos);
	if (dot(n, see) < 0.0) n = -n;
	float v = dot(n, SUN);
	float lit = smoothstep(-0.02, 0.24, v) * (1.0 - 0.45 * storm_now);
	vec3 c = COLOR.rgb * mix(SHADE * (1.10 + 0.12 * n.y), SUNLIT * 1.05, lit);
	c += COLOR.rgb * smoothstep(0.70, 0.88, v) * 0.10;
	c += vec3(1.0, 0.95, 0.9) * pow(1.0 - clamp(dot(n, see), 0.0, 1.0), 3.0) * 0.12;
	c = mix(c, COLOR.rgb * 1.5, step(COLOR.a, 0.5)); // a = 0: a lamp or an eye, bright by itself
	c = mix(c, glow.rgb * 1.3, glow.a * 0.6);
	c = air(c, pos, CAMERA_POSITION_WORLD);
	c = mix(c, COLOR.rgb * 1.08, step(COLOR.a, 0.5) * 0.75);
	ALBEDO = mix(c, vec3(1.25, 1.18, 1.05), clamp(flash, 0.0, 1.0) * 0.75);
}

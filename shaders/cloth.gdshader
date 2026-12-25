// Washing on a line, flags, banners: one sheet that hangs from its upper edge (UV.y = 0) and moves with the wind.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/air.gdshaderinc"
instance uniform vec4 glow : source_color, instance_index(0) = vec4(0.0);
varying vec3 pos;
varying vec3 nrm;
varying float fold_;
void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 out_ = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float t = TIME * (2.1 + storm_now) + pos.x * 0.9 + pos.z * 0.7;
	float s = UV.y;
	float w = sin(t + s * 2.4) * 0.6 + sin(t * 1.7 + UV.x * 3.0 + s * 3.0) * 0.4;
	pos += out_ * (w * 0.17 + 0.06) * s * (1.0 + 0.8 * storm_now);
	pos.y += abs(w) * 0.05 * s;
	fold_ = cos(t + s * 2.4) * s;
	nrm = normalize(out_ + vec3(0.0, fold_ * 0.45, 0.0));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(pos, 1.0);
}
void fragment() {
	if (in_the_way(pos, CAMERA_POSITION_WORLD, FRAGCOORD.xy)) discard;
	vec3 n = normalize(nrm);
	vec3 see = normalize(CAMERA_POSITION_WORLD - pos);
	if (dot(n, see) < 0.0) n = -n;
	float v = dot(n, SUN);
	float lit = smoothstep(-0.10, 0.35, v) * (1.0 - 0.45 * storm_now);
	vec3 c = COLOR.rgb * mix(SHADE * 1.15, SUNLIT * 1.05, lit);
	c = mix(c, COLOR.rgb * vec3(1.18, 1.05, 0.88), smoothstep(0.0, 0.7, -v) * 0.6 * (1.0 - 0.6 * storm_now)); // the light through it
	c *= 0.92 + 0.12 * fold_;
	c = mix(c, glow.rgb * 1.2, glow.a * 0.5);
	ALBEDO = air(c, pos, CAMERA_POSITION_WORLD);
}

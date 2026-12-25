// The ink line round an umbrella: the same shape a little bigger, pushed away from the eye so only its rim shows.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/air.gdshaderinc"
#include "res://shaders/canopy.gdshaderinc"
uniform vec3 ink : source_color = vec3(0.13, 0.06, 0.10);
uniform float width = 0.012;
uniform float thins = 0.0;
instance uniform float dissolve : instance_index(2) = 0.0;
varying vec3 pos;
varying vec3 off;
varying vec3 eye_;
varying vec3 q;
void vertex() {
	vec3 p, n;
	unfold(VERTEX, NORMAL, UV, UV2, COLOR.a, p, n);
	pos = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	n = normalize((MODEL_MATRIX * vec4(n, 0.0)).xyz);
	float w = width * clamp(length(pos - CAMERA_POSITION_WORLD) * 0.15, 0.7, 5.0);
	if (COLOR.a < 0.25) {
		vec3 out_ = (MODEL_MATRIX * vec4(fold(UV.x, UV.y + 0.05) - fold(UV.x, max(UV.y - 0.02, 0.0)), 0.0)).xyz;
		pos += normalize(out_ + vec3(0.0001)) * w * 1.3 * smoothstep(0.9, 1.0, UV.y);
	}
	q = vec3(UV, COLOR.a);
	off = pos - MODEL_MATRIX[3].xyz;
	eye_ = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	vec3 see = normalize(pos - CAMERA_POSITION_WORLD);
	// paper is seen from both sides: its line always lies behind it
	pos += n * w * (COLOR.a < 0.25 ? 0.6 * sign(dot(n, see)) : 1.0);
	pos += see * w * 3.4;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(pos, 1.0);
}
void fragment() {
	if (dissolve > 0.02) discard;
	if (see_through(off, eye_, q.xy, q.z, FRAGCOORD.xy)) discard;
	if (thins > 0.5 && in_the_way(pos, CAMERA_POSITION_WORLD, FRAGCOORD.xy)) discard;
	ALBEDO = air(ink, pos, CAMERA_POSITION_WORLD);
}

// The ink line round a figure: its back faces, pushed out a little (always about the same on the screen).
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
#include "res://shaders/air.gdshaderinc"
uniform vec3 ink : source_color = vec3(0.16, 0.08, 0.16);
uniform float width = 0.013;
instance uniform float dissolve : instance_index(2) = 0.0;
instance uniform float veil : instance_index(3) = 0.0;
varying vec3 pos;
void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float d = length(pos - CAMERA_POSITION_WORLD);
	pos += n * width * clamp(d * 0.16, 0.7, 3.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(pos, 1.0);
}
void fragment() {
	if (dissolve > 0.02 || veil > 0.3) discard;
	ALBEDO = air(ink, pos, CAMERA_POSITION_WORLD);
}

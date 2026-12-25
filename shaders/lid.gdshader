// The grass on top of a floating isle.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
#include "res://shaders/air.gdshaderinc"
#include "res://shaders/land.gdshaderinc"
varying vec3 pos;
void vertex() { pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 b = texture(noise, pos.xz * 0.23).rgb;
	ALBEDO = air(turf(pos.xz, 0.0) * SUNLIT * (0.95 + 0.25 * b.r) * (1.0 - 0.3 * storm_now), pos, CAMERA_POSITION_WORLD);
}

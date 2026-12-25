// An umbrella's shadow, folded like the umbrella. Otherwise as shadow.gdshader: a figure's shadow: the figure itself, laid along the sunlight onto the table of heights, so it bends over every
// step and slope. The stencil keeps limbs that overlap from darkening the ground twice.
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
stencil_mode read, write, compare_not_equal, 7;
#include "res://shaders/canopy.gdshaderinc"
uniform sampler2D height : filter_linear, repeat_disable;
instance uniform float dissolve : instance_index(2) = 0.0;
instance uniform float stand : instance_index(4) = -999.0; // the floor under him when that is a bridge, an isle or a roof
varying float fade;
float land(vec2 p) { return max(textureLod(height, (p + 60.5) / 121.0, 0.0).r, stand); }
void vertex() {
	vec3 a, b;
	unfold(VERTEX, NORMAL, UV, UV2, COLOR.a, a, b);
	vec3 p = (MODEL_MATRIX * vec4(a, 1.0)).xyz;
	vec2 slant = vec2(0.62, 0.36); // steeper than the sun, so it stays by his feet when he is high up
	float t = max(p.y - land(p.xz), 0.0);
	t = max(p.y - land(p.xz + slant * t), 0.0);
	t = max(p.y - land(p.xz + slant * t), 0.0);
	fade = 1.0 - smoothstep(3.0, 26.0, t);
	p.xz += slant * t;
	p.y = land(p.xz) + 0.03;
	p += normalize(CAMERA_POSITION_WORLD - p) * 0.10;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() {
	ALBEDO = vec3(0.05, 0.12, 0.16);
	ALPHA = 0.42 * mix(0.35, 1.0, fade) * (1.0 - dissolve);
}

// What lies behind a gate: a skin of coloured mist, turning, brighter toward its edge. You walk through it.
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
#include "res://shaders/air.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 near : source_color = vec3(1.0, 0.85, 0.6);
uniform vec3 far : source_color = vec3(0.4, 0.7, 1.0);
varying vec3 pos;
void vertex() { pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 0.98) discard;
	float a = atan(p.y, p.x) + r * 2.6 - TIME * 0.35;
	vec2 q = vec2(cos(a), sin(a)) * r;
	float n = texture(noise, q * 0.33 + TIME * 0.012).r * 0.65 + texture(noise, q * 0.9 - TIME * 0.02).g * 0.45;
	vec3 c = mix(far, near, smoothstep(0.35, 0.75, n));
	c += vec3(1.0, 0.97, 0.88) * (smoothstep(0.70, 1.0, r) * 0.55 + smoothstep(0.60, 0.72, n) * 0.35);
	c += vec3(1.0) * smoothstep(0.55, 0.0, r) * 0.18;
	ALBEDO = mix(c, air(c, pos, CAMERA_POSITION_WORLD), 0.35);
	// close by it thins, so that he walks into light and not into a wall
	ALPHA = mix(0.55, 0.93, smoothstep(0.2, 0.9, r)) * smoothstep(0.6, 3.2, distance(pos, CAMERA_POSITION_WORLD));
}

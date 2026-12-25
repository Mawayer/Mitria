// Long shafts of sun through the clouds.
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;
global uniform float now;
global uniform float storm_now;
uniform float strength = 1.0;
varying vec2 uv;
void vertex() { uv = UV; }
void fragment() {
	float x = uv.x * 2.0 - 1.0;
	float a = pow(max(1.0 - abs(x), 0.0), 1.6) * smoothstep(0.0, 0.25, uv.y) * smoothstep(1.0, 0.45, uv.y);
	a *= 0.75 + 0.25 * sin(now * 0.4 + uv.x * 5.0 + VERTEX.x * 0.01);
	ALBEDO = mix(vec3(1.0, 0.96, 0.82), vec3(1.0, 0.80, 0.48), storm_now) * a * strength * mix(0.20, 0.15, storm_now);
}

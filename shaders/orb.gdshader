// A ball of spirit fire, always facing the eye.
shader_type spatial;
render_mode unshaded, cull_disabled, blend_premul_alpha, depth_draw_never, shadows_disabled;
global uniform float now;
instance uniform vec4 col : source_color, instance_index(0) = vec4(1.0);
varying vec2 at;
varying float seed;
void vertex() {
	at = VERTEX.xy;
	vec3 o = MODEL_MATRIX[3].xyz;
	seed = o.x + o.z;
	float s = length(MODEL_MATRIX[0].xyz);
	vec3 p = o + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * s;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() {
	float r = length(at);
	float a = atan(at.y, at.x);
	float wob = 0.06 * sin(a * 3.0 + now * 11.0) + 0.05 * sin(a * 5.0 - now * 15.0);
	float core = 1.0 - smoothstep(0.26, 0.40, r + wob);
	float glow = pow(max(1.0 - r, 0.0), 2.2);
	ALBEDO = (col.rgb * glow * 1.1 + mix(col.rgb, vec3(1.0), 0.75) * core) * col.a;
	ALPHA = clamp(core * 0.95 + glow * 0.45, 0.0, 1.0) * col.a;
}

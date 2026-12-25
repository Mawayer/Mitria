// Petals on the wind, everywhere the camera goes: like the grass, each finds its own spot in the world.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
global uniform float now;
uniform vec3 eye = vec3(0.0);
uniform vec4 near_col : source_color = vec4(1.0, 0.72, 0.84, 1.0);
uniform float gale = 0.0;
uniform float span = 34.0;
varying vec2 at;
varying float seed;
void vertex() {
	vec3 spot = MODEL_MATRIX[3].xyz;
	seed = INSTANCE_CUSTOM.r;
	float t = now * (1.0 + gale * 2.2);
	vec3 p = spot + vec3(1.35 * t + 1.6 * sin(t * 0.5 + seed * 20.0), -0.62 * t * (0.6 + seed), 0.7 * t + 1.4 * cos(t * 0.43 + seed * 31.0));
	p += floor((eye - p) / span + 0.5) * span;
	float s = t * (1.5 + 2.0 * seed) + seed * 40.0;
	float d = length(p - eye);
	float size = 0.075 * (0.7 + 0.7 * seed) * smoothstep(span * 0.5, span * 0.36, d) * smoothstep(0.8, 2.2, d);
	vec2 q = vec2(VERTEX.x * cos(s * 1.3), VERTEX.y);
	q = mat2(vec2(cos(s), sin(s)), vec2(-sin(s), cos(s))) * q;
	p += (INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y) * size;
	at = VERTEX.xy;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() {
	vec2 q = vec2(at.x * 1.5, at.y);
	if (length(q) > 0.95) discard;
	ALBEDO = near_col.rgb * (0.90 + 0.25 * seed + 0.1 * at.y);
}

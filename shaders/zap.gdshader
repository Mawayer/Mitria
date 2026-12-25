// A flash of lightning between two points: a crooked ribbon that always turns its face to the eye and jumps to a new
// line many times a second.
shader_type spatial;
render_mode unshaded, cull_disabled, blend_premul_alpha, depth_draw_never, shadows_disabled;
global uniform float now;
instance uniform vec4 col : source_color, instance_index(0) = vec4(1.0, 0.86, 0.35, 1.0);
instance uniform vec4 how : instance_index(1) = vec4(0.0, 0.2, 0.2, 0.0); // born, lasts, width, seed
varying float k;
const float PARTS = 14.0;
float h(float n) { return fract(sin(n * 127.1 + 311.7) * 43758.5453) * 2.0 - 1.0; }
vec3 spot(float i, float seed, mat4 m) {
	float u = clamp(i / PARTS, 0.0, 1.0);
	float long = length(m[0].xyz);
	float far = clamp(long * 0.075, 0.10, 0.95) * smoothstep(0.0, 0.12, u) * smoothstep(1.0, 0.88, u);
	return (m * vec4(u, 0.0, 0.0, 1.0)).xyz + (normalize(m[1].xyz) * h(i + seed) + normalize(m[2].xyz) * h(i * 1.7 + seed + 9.0)) * far;
}
void vertex() {
	k = clamp((now - how.x) / how.y, 0.0, 1.0);
	float seed = how.w * 57.0 + floor(k * 5.0) * 13.1;
	float i = floor(UV.x * PARTS + 0.5);
	vec3 p = spot(i, seed, MODEL_MATRIX);
	vec3 way = spot(i + 1.0, seed, MODEL_MATRIX) - spot(i - 1.0, seed, MODEL_MATRIX);
	vec3 side = normalize(cross(way, CAMERA_POSITION_WORLD - p) + vec3(0.0001));
	p += side * (UV.y - 0.5) * 2.0 * how.z * (1.0 - 0.55 * k) * (0.55 + 0.45 * smoothstep(1.0, 0.6, UV.x));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() {
	float v = abs(UV.y - 0.5) * 2.0;
	float core = smoothstep(0.42, 0.22, v);
	float glow = pow(1.0 - v, 2.0);
	float on = 1.0 - smoothstep(0.55, 1.0, k);
	ALBEDO = (mix(col.rgb, vec3(1.0), core) * max(core, glow * 0.8)) * on * 1.25;
	ALPHA = max(core, glow * 0.55) * on;
}

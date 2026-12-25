// Every flower of the meadow. It sleeps in the ground until an umbrella opens over it (the bloom map), then springs up.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/air.gdshaderinc"
#include "res://shaders/land.gdshaderinc"
varying vec3 tint;
varying vec3 pos;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float seed = INSTANCE_CUSTOM.r;
	float b = textureLod(bloom, land_uv(o.xz), 0.0).r;
	float k = smoothstep(INSTANCE_CUSTOM.g, INSTANCE_CUSTOM.g + 0.35, b);
	k = k * (1.0 + 0.35 * sin(k * 3.1416));
	k *= smoothstep(1.3, 3.4, distance(CAMERA_POSITION_WORLD, o));
	vec3 v = mat3(MODEL_MATRIX) * VERTEX;
	if (VERTEX.y > 0.25) { // the head turns its face half toward you
		vec3 mid = mat3(MODEL_MATRIX) * vec3(0.0, 0.285, 0.0);
		vec3 up = normalize(normalize(CAMERA_POSITION_WORLD - o) * vec3(1.0, 0.5, 1.0) * 0.85 + vec3(0.0, 0.62, 0.0));
		vec3 side = normalize(cross(up, vec3(0.31, 0.0, 0.95)));
		vec3 q = v - mid;
		v = mid + side * q.x + up * q.y + cross(side, up) * q.z;
	}
	vec3 p = v * vec3(mix(0.3, 1.0, k), k, mix(0.3, 1.0, k));
	float t = TIME * 1.5 + o.x * 0.4 + o.z * 0.3;
	p.xz += vec2(sin(t), cos(t * 0.8)) * 0.07 * VERTEX.y * (1.0 + storm_now);
	p += o;
	if (k < 0.02) p = vec3(0.0, -200.0, 0.0);
	pos = p;
	vec3 c = COLOR.a > 0.5 ? COLOR.rgb : INSTANCE_CUSTOM.b < 0.25 ? vec3(1.0, 0.98, 0.94) : INSTANCE_CUSTOM.b < 0.45 ? vec3(1.0, 0.52, 0.64) : INSTANCE_CUSTOM.b < 0.62 ? vec3(1.0, 0.80, 0.22) : INSTANCE_CUSTOM.b < 0.80 ? vec3(0.62, 0.50, 0.98) : vec3(1.0, 0.42, 0.26);
	float sun = textureLod(plot, land_uv(o.xz), 0.0).r * mix(0.7, 1.0, cloud_shade(o.xz)) * (1.0 - 0.35 * storm_now);
	if (COLOR.a < 0.5) c *= mix(vec3(1.0), c, 1.0 - COLOR.r) * mix(0.8, 1.0, COLOR.r);
	tint = c * mix(SHADE * 1.15, SUNLIT * 1.02, sun) * mix(0.8, 1.06, clamp(VERTEX.y * 3.0, 0.0, 1.0));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() { ALBEDO = air(tint, pos, CAMERA_POSITION_WORLD); }

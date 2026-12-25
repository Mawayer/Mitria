// A square of tufts that goes along with the camera: each keeps its own spot in the world, so nothing has to be moved.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/air.gdshaderinc"
#include "res://shaders/land.gdshaderinc"
uniform float span = 50.0;
uniform vec3 hero = vec3(0.0, -99.0, 0.0);
uniform vec3 eye = vec3(0.0);
varying vec3 tint;
varying vec3 pos;
void vertex() {
	vec2 spot = MODEL_MATRIX[3].xz;
	vec2 at = spot + floor((eye.xz - spot) / span + 0.5) * span;
	vec2 uv = land_uv(at);
	vec3 pl = textureLod(plot, uv, 0.0).rgb;
	float bl = textureLod(bloom, uv, 0.0).r;
	float h = land_h(at);
	float d = distance(at, eye.xz);
	float seed = fract(sin(dot(at, vec2(12.98, 78.2))) * 43758.5);
	float grow = smoothstep(span * 0.5, span * 0.32, d) * smoothstep(0.35, 0.8, pl.g);
	grow *= (0.32 + 0.42 * seed * seed) * (1.0 + 0.30 * bl);
	if (max(abs(at.x), abs(at.y)) > 59.0) grow = 0.0;
	float up = VERTEX.y;
	vec3 p = mat3(MODEL_MATRIX) * VERTEX * vec3(1.0, grow, 1.0);
	p += vec3(at.x, h - 0.04, at.y);
	float t = TIME * (1.7 + storm_now) + at.x * 0.22 + at.y * 0.17;
	vec2 wind = vec2(sin(t) + 0.45 * sin(t * 2.3 + at.y), 0.6 * sin(t * 0.8 + at.x)) * (0.13 + 0.14 * storm_now);
	vec2 away = p.xz - hero.xz;
	float push = smoothstep(1.3, 0.2, length(away)) * smoothstep(1.6, 0.0, abs(p.y - hero.y));
	p.xz += (wind + normalize(away + 0.001) * push * 0.7) * up * grow;
	p.y -= push * 0.35 * up * grow;
	if (grow < 0.05) p = vec3(0.0, -200.0, 0.0);
	pos = p;
	float tip = clamp(up / 0.62, 0.0, 1.0);
	vec3 g = turf(at, 0.0);
	vec3 c = g * mix(0.80, 1.34 + 0.30 * seed, tip) * mix(vec3(1.0), vec3(1.06, 1.05, 0.82), tip * (0.6 + 0.6 * bl));
	float sun = pl.r * mix(0.62, 1.0, cloud_shade(at)) * (1.0 - 0.45 * storm_now);
	tint = c * mix(SHADE * 1.08, SUNLIT * 1.10, sun);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
void fragment() { ALBEDO = air(tint, pos, CAMERA_POSITION_WORLD); }

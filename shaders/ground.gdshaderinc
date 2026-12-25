#include "res://shaders/air.gdshaderinc"
#include "res://shaders/land.gdshaderinc"
varying vec3 pos;
varying vec3 nrm;
#ifdef PAVED
uniform sampler2D paving : filter_linear_mipmap, repeat_enable; // r: each stone's tone, g: the joints, b: its rounded edge
uniform float square = 14.5; // so far from the middle the stones lie in rings
uniform vec2 middle = vec2(0.0);
uniform vec3 sand = vec3(0.0, 0.0, 0.0); // a round of raked sand: where, and how wide
float chance(vec2 p) { return fract(sin(dot(p, vec2(12.98, 78.23))) * 43758.5); }
vec3 stones(vec2 at, vec3 fine, out float wet) {
	vec2 p = at - middle;
	float r = length(p);
	vec3 a = texture(paving, p * 0.185).rgb;
	vec3 c = mix(vec3(0.60, 0.53, 0.47), vec3(0.86, 0.77, 0.66), a.r);
	if (r < square) {
		float wide = 1.16;
		float ring = floor(r / wide);
		float n = max(6.0, floor(ring * 5.0 + 3.0));
		float u = (atan(p.y, p.x) / 6.28318 + 0.5) * n + ring * 0.37;
		vec2 f = vec2(fract(u), fract(r / wide));
		vec2 e = min(f, 1.0 - f) * vec2(6.28318 * (ring + 0.5) * wide / n, wide);
		float in_ = min(e.x, e.y);
		float t = chance(vec2(floor(u), ring));
		c = mix(vec3(0.70, 0.62, 0.55), vec3(0.93, 0.85, 0.74), t);
		if (ring == 4.0 || ring == 9.0) c = mix(vec3(0.72, 0.27, 0.20), vec3(0.88, 0.42, 0.29), t);
		if (ring == 10.0 || ring == 3.0) c = mix(vec3(0.24, 0.42, 0.56), vec3(0.38, 0.58, 0.68), t);
		a.g = smoothstep(0.050, 0.015, in_);
		a.b = smoothstep(0.02, 0.16, in_);
	}
	c *= (0.90 + 0.16 * fine.g) * mix(0.80, 1.0, a.b);
	c = mix(c, vec3(0.36, 0.34, 0.30), a.g * 0.85);
	wet = smoothstep(0.56, 0.62, texture(noise, p * 0.043 + 0.17).r + (a.b - 0.5) * 0.05) * (1.0 - a.g * 0.3);
	float off = distance(at, sand.xy);
	if (off < sand.z) {
		float rake = 0.5 + 0.5 * sin(off * 21.0 + (fine.r - 0.5) * 1.6);
		vec3 s = mix(vec3(0.66, 0.62, 0.56), vec3(0.90, 0.87, 0.80), 0.35 + 0.35 * fine.g + 0.30 * rake); // pale, so that gold and yellow stand out on it
		float edge = smoothstep(sand.z - 0.62, sand.z - 0.52, off) * smoothstep(sand.z, sand.z - 0.08, off);
		s = mix(s, mix(vec3(0.72, 0.27, 0.20), vec3(0.88, 0.42, 0.29), fine.g), edge); // a painted rim
		s = mix(s, vec3(0.97, 0.94, 0.88), smoothstep(0.07, 0.03, abs(off - 2.2)));   // and a small ring in the middle
		c = s;
		wet = 0.0;
	}
	return c;
}
#endif
void vertex() { pos = VERTEX; nrm = NORMAL; }
void fragment() {
	vec3 n = normalize(nrm);
	vec4 pl = texture(plot, land_uv(pos.xz));
	float bl = texture(bloom, land_uv(pos.xz)).r;
	vec3 fine = texture(noise, pos.xz * 0.31).rgb;
	vec3 brush = texture(noise, vec2(pos.x * 0.16 + pos.z * 0.05, pos.z * 0.5)).rgb;
	vec3 grass = turf(pos.xz, 0.0) * (0.86 + 0.22 * fine.g + 0.12 * brush.r);
	grass = mix(grass, grass * vec3(1.16, 1.14, 0.86) + vec3(0.03, 0.035, 0.0), bl);
	vec3 earth = mix(vec3(0.44, 0.31, 0.17), vec3(0.62, 0.47, 0.27), fine.r * 0.7 + brush.g * 0.4);
	vec3 top = mix(grass, earth, smoothstep(0.42, 0.60, pl.b + (fine.g - 0.5) * 0.30));
#ifdef PAVED
	float wet;
	vec3 laid = stones(pos.xz, fine, wet);
	float here = smoothstep(0.35, 0.60, pl.a + (fine.g - 0.5) * 0.35);
	top = mix(top, laid, here);
	wet *= here;
#endif
	float steep = smoothstep(0.80, 0.62, n.y + (fine.r - 0.5) * 0.12);
	float side = abs(n.x) > abs(n.z) ? pos.z : pos.x;
	vec3 r1 = texture(noise, vec2(side * 0.05, pos.y * 0.09)).rgb;
	float bed = sin(pos.y * 1.5 + r1.r * 7.0);
	vec3 rock = mix(vec3(0.33, 0.26, 0.24), vec3(0.66, 0.55, 0.45), clamp(0.45 + 0.28 * bed + 0.9 * (r1.g - 0.5), 0.0, 1.0));
#ifdef PAVED
	rock = mix(rock, vec3(0.80, 0.70, 0.60), 0.38);  // the banks of the quay are seen from close by
#endif
	vec3 base = mix(top, rock, steep);
	float sun = smoothstep(0.02, 0.45, dot(n, SUN)) * pl.r * mix(0.62, 1.0, cloud_shade(pos.xz));
	sun *= 1.0 - 0.45 * storm_now;
	vec3 c = base * mix(SHADE * 1.05, SUNLIT * 1.12, sun);
#ifdef PAVED
	vec3 see = normalize(pos - CAMERA_POSITION_WORLD);
	vec3 up = reflect(see, vec3(0.0, 1.0, 0.0));
	float shiver = texture(noise, pos.xz * 0.35 + vec2(TIME * 0.05, -TIME * 0.03)).g;
	vec3 sky = mix(horizon(up), vec3(0.24, 0.56, 0.95) * mix(1.0, 0.45, storm_now), smoothstep(0.05, 0.75, up.y + (shiver - 0.5) * 0.25));
	c = mix(c * mix(1.0, 0.78, wet), sky, wet * (1.0 - steep) * mix(0.16, 0.74, pow(1.0 - clamp(-see.y, 0.0, 1.0), 2.5)));
#endif
	ALBEDO = air(c, pos, CAMERA_POSITION_WORLD);
}

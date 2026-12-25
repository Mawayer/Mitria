// A living umbrella: oiled paper the light comes through, lacquered ribs, and an eye that opens when the paper does.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/air.gdshaderinc"
#include "res://shaders/canopy.gdshaderinc"
uniform vec3 cloth : source_color = vec3(0.86, 0.17, 0.12);
uniform vec3 cloth2 : source_color = vec3(0.60, 0.08, 0.10);
uniform vec3 mark : source_color = vec3(1.0, 0.80, 0.45);
uniform int pattern = 0;    // 0 plain, 1 flowers, 2 rays, 3 waves, 4 plates of metal, 5 patches, 6 plain and mended twice
uniform float eye_size = 0.0;
uniform vec3 iris : source_color = vec3(0.75, 0.08, 0.06);
uniform float thins = 0.0;  // thins out before the camera (the great ones)
instance uniform vec4 glow : source_color, instance_index(0) = vec4(0.0);
instance uniform float flash : instance_index(1) = 0.0;
instance uniform float dissolve : instance_index(2) = 0.0;
instance uniform vec4 look : instance_index(6) = vec4(0.0, 0.0, 1.0, 0.0); // the pupil, the lid, which way is up for the eye
varying vec3 pos;
varying vec3 nrm;
varying vec2 q;
varying float part;
varying vec3 off;
varying vec3 eye_;
void vertex() {
	vec3 p, n;
	part = COLOR.a;
	unfold(VERTEX, NORMAL, UV, UV2, part, p, n);
	pos = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	nrm = normalize((MODEL_MATRIX * vec4(n, 0.0)).xyz);
	q = UV;
	off = pos - MODEL_MATRIX[3].xyz;
	eye_ = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(pos, 1.0);
}
float blossom(vec2 p, float turn) {
	float a = atan(p.y, p.x) + turn;
	return length(p) - (0.60 + 0.26 * abs(cos(a * 2.5)));
}
void fragment() {
	if (thins > 0.5 && in_the_way(pos, CAMERA_POSITION_WORLD, FRAGCOORD.xy)) discard;
	if (see_through(off, eye_, q, part, FRAGCOORD.xy)) discard;
	if (dissolve > 0.0 && fract(sin(dot(floor(FRAGCOORD.xy / 2.0), vec2(12.98, 78.23))) * 43758.5) < dissolve) discard;
	vec3 base = COLOR.rgb;
	float paper = 0.0;
	if (part < 0.25) {
		paper = 1.0;
		float f = fract(q.x);
		float near = min(f, 1.0 - f);
		float ang = 6.28318 * q.x / ribs;
		vec2 flat_ = q.y * vec2(cos(ang), sin(ang));
		base = mix(cloth, cloth2, smoothstep(0.55, 0.0, q.y) * 0.45);
		if (pattern == 1) {
			float gore = floor(q.x);
			vec2 c = vec2((f - 0.5) * 3.2 * q.y, (q.y - 0.62) * 3.0);
			float odd = mod(gore, 2.0);
			base = mix(base, odd > 0.5 ? cloth2 : cloth, 0.85);
			float d = blossom(c * 2.6 + vec2(0.0, odd * 0.5 - 0.2), gore * 1.7);
			float d2 = blossom((c - vec2(0.36, 0.62)) * 5.0, gore);
			float d3 = blossom((c + vec2(0.30, 0.95 - odd * 0.3)) * 5.5, gore * 0.7);
			base = mix(base, mark, step(min(d, min(d2, d3)), 0.0) * 0.92);
			base = mix(base, cloth2 * 1.15, step(length(c * 2.6 + vec2(0.0, odd * 0.5 - 0.2)), 0.20));
		} else if (pattern == 2) {
			float ray = smoothstep(0.02, 0.0, abs(q.y - 0.80 - 0.05 * cos(q.x * 6.28318)) - 0.018);
			base = mix(base, mark, ray * 0.9);
			base = mix(base, mark, smoothstep(0.012, 0.0, abs(q.y - 0.95) - 0.010) * 0.8);
		} else if (pattern == 3) {
			float w = q.y * 9.0 + 0.55 * sin(q.x * 12.566);
			base = mix(base, mark, step(0.86, fract(w)) * step(0.66, q.y) * 0.75);
		} else if (pattern == 4) {
			float row = floor(q.y * 4.0);
			float edge = min(fract(q.y * 4.0 + 0.12 * cos((f - 0.5) * 6.28318)), 1.0);
			base = mix(base, cloth2, smoothstep(0.16, 0.02, edge));
			base = mix(base, mark, smoothstep(0.75, 1.0, edge) * 0.35);
			base = mix(base, mark, step(length(vec2((f - 0.5) * q.y * 1.4, fract(q.y * 4.0) * 0.25 - 0.12)), 0.028));
		} else if (pattern == 5) { // the great one: mended for a thousand years, no two pieces alike
			float gore = floor(q.x);
			float y = q.y * 5.0 + 0.5 * mod(gore, 2.0);
			float row = floor(y);
			float h = fract(sin(dot(vec2(gore, row), vec2(12.98, 78.23))) * 43758.5);
			float h2 = fract(h * 37.7);
			base = h < 0.24 ? cloth : h < 0.40 ? mark : h < 0.56 ? vec3(0.22, 0.58, 0.60) : h < 0.70 ? cloth2 : h < 0.84 ? vec3(0.92, 0.42, 0.52) : vec3(0.25, 0.42, 0.74);
			vec2 c = vec2((f - 0.5) * q.y * 7.0, fract(y) * 2.6);
			float print = h2 < 0.35 ? smoothstep(0.24, 0.20, length(fract(c) - 0.5)) : h2 < 0.6 ? step(0.62, fract(c.x + c.y)) : h2 < 0.8 ? step(0.7, fract(c.y * 1.5)) : 0.0;
			base = mix(base, base * 1.28 + 0.06, print * 0.8);
			float seam = min(fract(y), 1.0 - fract(y));
			base = mix(base, vec3(1.0, 0.95, 0.82), step(0.03, seam) * step(seam, 0.055) * step(0.45, fract(f * 9.0)) * 0.85);
			base = mix(base, base * 0.6, smoothstep(0.03, 0.0, seam));
		} else if (pattern == 6) { // a beginner's: every other gore a shade darker, and two patches sewn on
			float gore = floor(q.x);
			base = mix(base, cloth2, 0.22 * mod(gore, 2.0));
			vec2 c = gore == 1.0 ? vec2((f - 0.52) * q.y * 3.4, (q.y - 0.66) * 3.2) : gore == 5.0 || gore == 4.0 ? vec2((f - 0.45) * q.y * 3.4, (q.y - 0.78) * 4.0) : vec2(9.0);
			float e = max(abs(c.x), abs(c.y));
			base = mix(base, gore == 1.0 ? mark : vec3(0.86, 0.45, 0.30), step(e, 0.62));
			base = mix(base, vec3(1.0, 0.97, 0.88), step(0.50, e) * step(e, 0.56) * step(0.45, fract((c.x + c.y) * 5.0)));
			base = mix(base, cloth2, smoothstep(0.80, 0.93, q.y) * 0.55);
		}
		base = mix(base, cloth2 * 0.72, smoothstep(0.035, 0.015, near * (0.25 + q.y)) * 0.85);
		base = mix(base, cloth2 * 0.85, smoothstep(0.955, 0.975, q.y));
		if (eye_size > 0.0) {
			vec2 c = flat_ - vec2(0.0, 0.50);
			vec2 up = normalize(look.zw + vec2(0.0001));
			vec2 e = vec2(dot(c, vec2(-up.y, up.x)), dot(c, up)) / eye_size;
			float lid = clamp(look.y, 0.0, 1.0);
			float shape = (1.0 - e.x * e.x) * 0.62;
			float upper = e.y - shape * (lid * 2.0 - 1.0), lower = -e.y - shape;
			float inside = max(upper, lower);
			if (abs(e.x) < 1.12) {
				float line = 0.075;
				base = mix(base, vec3(0.10, 0.03, 0.05), smoothstep(line + 0.03, line, max(max(e.y - shape, lower), abs(e.x) - 1.05)));
				if (inside < 0.0 && lid > 0.04) {
					vec2 i = e - vec2(clamp(look.x, -0.35, 0.35), 0.0);
					float r = length(i);
					base = vec3(1.0, 0.96, 0.88);
					base = mix(base, iris * (0.75 + 0.6 * smoothstep(0.1, 0.42, r)), smoothstep(0.44, 0.41, r));
					base = mix(base, vec3(0.10, 0.02, 0.04), max(smoothstep(0.20, 0.175, r), smoothstep(0.035, 0.0, abs(r - 0.43))));
					base = mix(base, vec3(1.0), smoothstep(0.10, 0.075, length(i - vec2(-0.13, 0.15))));
					base *= mix(0.80, 1.0, smoothstep(0.0, -0.16, upper));
				} else if (max(e.y - shape, lower) < 0.0) {
					base = mix(cloth, cloth2, 0.35);
				}
			}
		}
	}
	vec3 n = normalize(nrm);
	vec3 see = normalize(CAMERA_POSITION_WORLD - pos);
	bool back = dot(n, see) < 0.0;
	if (back) n = -n;
	float v = dot(n, SUN);
	float lit = smoothstep(-0.05, 0.22, v);
	vec3 c = base * mix(SHADE * 1.12, SUNLIT * 1.06, lit);
	// the light through the paper
	float through = paper * smoothstep(0.0, 0.7, -v) * (1.0 - 0.6 * storm_now);
	c = mix(c, base * vec3(1.28, 1.08, 0.88), through * 0.8);
	float shine = pow(max(dot(reflect(-see, n), SUN), 0.0), paper > 0.5 ? 12.0 : 26.0);
	c += mix(vec3(0.20), base * 1.4 + 0.25, 1.0 - paper) * shine * (1.0 - 0.5 * storm_now);
	float edge = 1.0 - clamp(dot(n, see), 0.0, 1.0);
	c += vec3(1.0, 0.93, 0.84) * pow(edge, 3.0) * 0.16;
	vec3 lamp = base * (1.0 + 0.55 * glow.a) + glow.rgb * glow.a * (0.16 + 0.5 * pow(edge, 2.0));
	c = air(c, pos, CAMERA_POSITION_WORLD);
	c = mix(c, lamp, clamp(glow.a, 0.0, 1.0) * 0.72);
	ALBEDO = mix(c, vec3(1.25, 1.18, 1.05), clamp(flash, 0.0, 1.0) * 0.75);
}

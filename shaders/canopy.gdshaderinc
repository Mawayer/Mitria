// The one shape of every umbrella here, folded and unfolded by a number: open = 0 is a blade, 1 a roof, a little more
// is the snap of it. UV.x counts along the ribs (a whole number is a rib), UV.y goes from the tip to the edge and past it.
uniform float ribs = 8.0;
uniform float gauze = 0.0;  // one he stands under: its near half thins to a mesh, the ribs and the rim stay
bool see_through(vec3 off, vec3 eye, vec2 uv, float part_, vec2 dot_at) {
	if (gauze < 0.02) return false;
	float f = fract(uv.x);
	float thin = 1.0;
	if (part_ > 0.25) {
		if (length(off.xz) < 1.0) return false;
		thin = 0.72;
	} else if (uv.y > 0.93 || uv.y < 0.10 || min(f, 1.0 - f) * uv.y < 0.022) {
		thin = 0.55;
	}
	vec2 q = mod(floor(dot_at), 4.0);
	return fract((q.x * 4.0 + q.y * 7.0 + q.x * q.y * 3.0) / 16.0) < gauze * thin * smoothstep(-0.25, 0.1, dot(normalize(off.xz), normalize(eye.xz)));
}
uniform float len = 0.74;   // a rib
uniform float top = 1.0;    // how high on the shaft the ribs start
uniform float dome = 0.62;
uniform float wide = 1.0;   // how thick it is when folded
uniform float twist = 1.3;  // how far the paper is wound round the shaft when folded
instance uniform float open : instance_index(5) = 1.0;

vec3 fold(float u, float s) {
	float b = 1.0 - abs(fract(u) * 2.0 - 1.0);
	b = b * (2.0 - b);
	float o = clamp(open, 0.0, 1.35);
	float shut = 1.0 - min(o, 1.0);
	float e = min(s, 1.0);
	float k = s * (1.0 - 0.13 * b * e * e);
	float phi = mix(0.05, 1.42 - dome * k * 0.5, o);
	float r = len * k * sin(phi) * (1.0 - 0.06 * b * o);
	r += len * wide * shut * shut * (0.105 * sin(3.1416 * pow(min(k, 1.0), 0.72)) + 0.055 * smoothstep(0.86, 1.0, k)) * (1.0 - 0.38 * b);
	float a = 6.28318 * u / ribs + shut * k * twist;
	return vec3(cos(a) * r, top - len * k * cos(phi) - max(s - 1.0, 0.0) * max(s - 1.0, 0.0) * len * 2.2 * o, sin(a) * r);
}

// p and n of this corner, before the model matrix
void unfold(vec3 v, vec3 vn, vec2 uv, vec2 off, float rigid, out vec3 p, out vec3 n) {
	if (rigid > 0.75) { p = v; n = vn; return; }
	float s = max(uv.y, 0.015);
	p = fold(uv.x, s);
	vec3 pu = fold(uv.x + 0.04, s) - fold(uv.x - 0.04, s);
	vec3 ps = fold(uv.x, s + 0.03) - fold(uv.x, s - 0.012);
	n = normalize(cross(pu, ps) + vec3(0.0, 0.00001, 0.0));
	if (uv.y < 0.01) { p = vec3(0.0, top, 0.0); n = vec3(0.0, 1.0, 0.0); }
	p += normalize(pu + vec3(0.00001)) * off.x + n * off.y;
}

// One weather for everything, from a bright sunshower (0) to the drummer's storm (1). Written once, used by all shaders.
const vec3 SUN = vec3(-0.647, 0.669, -0.367);
const vec3 SUNLIT = vec3(1.13, 1.06, 0.90);
const vec3 SHADE = vec3(0.58, 0.64, 0.86);

global uniform float storm_now;
global uniform vec3 hero_at;
global uniform vec4 warm_at; // the sunlight the red umbrella lets out: where, and how far it reaches
global uniform float warm_now;
global uniform vec4 mood; // the colour this place gives its distance, and how much of it
global uniform float mist; // how near the distance begins: 1 on a clear day

// What stands between the eye and the hero, or right before the lens, thins out. True: leave this dot away.
bool in_the_way(vec3 p, vec3 eye, vec2 dot_at) {
	vec3 h = hero_at - eye;
	vec3 d = p - eye;
	float far = dot(d, d);
	float v = smoothstep(4.0, 1.6, sqrt(far));
	float l = length(h);
	if (l < 30.0) {
		h /= l;
		float t = dot(d, h);
		float r = sqrt(max(far - t * t, 0.0));
		v = max(v, step(0.0, t) * smoothstep(l - 0.6, l - 2.2, t) * smoothstep(2.3, 1.1, r));
	}
	if (v < 0.02) return false;
	vec2 q = mod(floor(dot_at), 4.0);
	return fract((q.x * 4.0 + q.y * 7.0 + q.x * q.y * 3.0) / 16.0) < v * 0.94;
}

vec3 horizon(vec3 d) {
	float s = max(dot(normalize(vec3(d.x, 0.0, d.z) + vec3(0.0001)), normalize(vec3(SUN.x, 0.0, SUN.z))), 0.0);
	vec3 fair = mix(vec3(0.66, 0.85, 1.0), vec3(1.0, 0.95, 0.84), s * s * 0.8);
	vec3 foul = mix(vec3(0.40, 0.49, 0.62), vec3(0.72, 0.66, 0.56), pow(s, 5.0) * 0.8);
	return mix(mix(fair, foul, storm_now), mood.rgb * mix(1.0, 0.72, storm_now), mood.a);
}

// the umbrella's own sunshine, stronger the darker the day
vec3 warmth(vec3 p) {
	float w = warm_now * smoothstep(warm_at.w, warm_at.w * 0.15, length(p - warm_at.xyz));
	return vec3(0.95, 0.66, 0.22) * w * (0.22 + 0.95 * storm_now);
}

vec3 air(vec3 c, vec3 p, vec3 eye) {
	c *= mix(vec3(1.0), vec3(0.50, 0.58, 0.72), storm_now) + warmth(p);
	vec3 d = p - eye;
	float far = length(d);
	float haze = 1.0 - exp(-pow(max(far * mist - 30.0, 0.0) * 0.0042, 1.3));
	c = mix(c, horizon(d), haze * 0.88);
	float low = smoothstep(-2.0, -16.0, p.y);
	return mix(c, horizon(d) * mix(vec3(1.02), vec3(0.92), storm_now), low * low);
}

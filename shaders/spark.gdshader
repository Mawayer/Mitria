// Every spark, petal, puff and star in one draw. Nothing moves them but time: the instance's matrix carries
// [velocity] [life, size, fall] [drag, spin, kind] [where it was born], its custom data the moment of birth.
shader_type spatial;
render_mode unshaded, cull_disabled, blend_premul_alpha, depth_draw_never, shadows_disabled;
global uniform float now;
varying vec4 col;
varying float kind;
varying float k;
varying vec2 at;
varying float low; // how far above the ground: light fades there and is not cut off by it

void vertex() {
	vec3 v = MODEL_MATRIX[0].xyz;
	float life = MODEL_MATRIX[1].x, size = MODEL_MATRIX[1].y, fall = MODEL_MATRIX[1].z;
	float drag = MODEL_MATRIX[2].x, spin = MODEL_MATRIX[2].y;
	kind = MODEL_MATRIX[2].z;
	vec3 o = MODEL_MATRIX[3].xyz;
	float age = now - INSTANCE_CUSTOM.r;
	k = age / max(life, 0.001);
	col = COLOR;
	at = VERTEX.xy;
	float slow = exp(-drag * age);
	vec3 p = o + v * (1.0 - slow) / drag - vec3(0.0, 0.5 * fall * age * age, 0.0);
	vec3 right = INV_VIEW_MATRIX[0].xyz, up = INV_VIEW_MATRIX[1].xyz;
	if (kind < 0.5) {
		vec3 dir = v * slow - vec3(0.0, fall * age, 0.0);
		float sp = length(dir);
		vec3 look = normalize(p - CAMERA_POSITION_WORLD);
		vec3 a = dir / max(sp, 0.001);
		vec3 b = normalize(cross(a, look) + 0.0001);
		p += a * VERTEX.y * size * (1.0 + sp * 0.11) + b * VERTEX.x * size * 0.34 * (1.0 - k * 0.7);
	} else if (kind < 1.5) {
		float s = spin * age + INSTANCE_CUSTOM.g * 6.28;
		float flip = cos(s * 1.7 + 1.0);
		vec2 q = vec2(VERTEX.x * flip, VERTEX.y);
		q = mat2(vec2(cos(s), sin(s)), vec2(-sin(s), cos(s))) * q;
		p += vec3(sin(age * 3.0 + INSTANCE_CUSTOM.g * 9.0), 0.0, cos(age * 2.3 + INSTANCE_CUSTOM.g * 7.0)) * 0.22 * min(age, 1.0);
		p += (right * q.x + up * q.y) * size * (1.0 - smoothstep(0.75, 1.0, k));
	} else if (kind > 4.5) {
		// a line that shoots out along v and thins to nothing
		float long = length(v);
		vec3 a = v / max(long, 0.001);
		vec3 b = normalize(cross(a, normalize(o - CAMERA_POSITION_WORLD)) + 0.0001);
		float out_ = 1.0 - pow(1.0 - clamp(k * 2.2, 0.0, 1.0), 3.0);
		p = o + a * (VERTEX.y * long * mix(0.35, 1.0, out_) + long * 0.25 * k) + b * VERTEX.x * size * (1.0 - k * k);
	} else {
		float grow = kind < 2.5 ? 1.0 + 1.6 * sqrt(clamp(k, 0.0, 1.0)) : (kind < 3.5 ? 1.0 - k * k : 1.0 + k * spin);
		p += (right * VERTEX.x + up * VERTEX.y) * size * grow;
	}
	low = INSTANCE_CUSTOM.a > 0.5 ? p.y - INSTANCE_CUSTOM.b : 9.0;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
	if (age < 0.0 || k > 1.0 || life <= 0.0) POSITION = vec4(2.0, 2.0, 2.0, 1.0);
}

void fragment() {
	vec2 p = at;
	float r = length(p);
	float ground = smoothstep(0.02, 0.45, low);
	if (kind < 0.5) {
		float a = (1.0 - smoothstep(0.2, 1.0, abs(p.x))) * (1.0 - smoothstep(0.3, 1.0, abs(p.y))) * (1.0 - k * k);
		ALBEDO = mix(col.rgb * 1.15, vec3(1.3), a * a * 0.45) * a;
		ALPHA = a * 0.85;
	} else if (kind < 1.5) {
		vec2 q = vec2(p.x * 1.55, p.y);
		float a = step(length(q), 0.95 - 0.35 * smoothstep(0.35, 0.0, abs(p.x)) * step(0.4, p.y));
		if (a < 0.5) discard;
		ALBEDO = col.rgb * (0.86 + 0.24 * p.y);
		ALPHA = 1.0;
	} else if (kind < 2.5) {
		float a = (1.0 - smoothstep(0.35, 1.0, r)) * col.a * (1.0 - k) * (1.0 - k) * ground;
		ALBEDO = col.rgb * a * (1.0 + 0.2 * p.y);
		ALPHA = a;
	} else if (kind < 3.5) {
		// a four pointed star of light: the moment of a hit
		float a = pow(max(1.0 - r, 0.0), 2.5) + 0.9 * max(0.0, 1.0 - abs(p.x) * 14.0 - abs(p.y) * 1.02) + 0.9 * max(0.0, 1.0 - abs(p.y) * 14.0 - abs(p.x) * 1.02);
		a = clamp(a * (1.0 - k), 0.0, 1.5) * ground;
		ALBEDO = mix(col.rgb, vec3(1.0), clamp(a - 0.45, 0.0, 1.0)) * a * 1.2;
		ALPHA = clamp(a * 0.9, 0.0, 1.0);
	} else if (kind > 4.5) {
		float side = abs(p.x) / max(1.0 - p.y * p.y, 0.02);
		float a = 1.0 - smoothstep(0.55, 1.0, side);
		ALBEDO = mix(col.rgb * 1.1, vec3(1.35), 1.0 - smoothstep(0.15, 0.55, side)) * a;
		ALPHA = a * 0.95;
	} else {
		// a thin ring opening in the air
		float w = 0.16 * (1.0 - k) + 0.02;
		float a = smoothstep(w, 0.0, abs(r - 0.86)) * (1.0 - k) * ground;
		ALBEDO = mix(col.rgb, vec3(1.0), a * 0.3) * a * 1.15;
		ALPHA = a * 0.85;
	}
}

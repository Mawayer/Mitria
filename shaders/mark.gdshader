// Everything drawn on the ground: warnings, waves, circles of light. The sheet reads the table of heights, so it
// lies on every slope and step and never sinks in.
shader_type spatial;
render_mode unshaded, cull_disabled, blend_premul_alpha, depth_draw_never, shadows_disabled;
global uniform float now;
uniform sampler2D height : filter_linear, repeat_disable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
instance uniform vec4 col : source_color, instance_index(0) = vec4(1.0, 0.3, 0.2, 1.0);
instance uniform vec4 how : instance_index(1) = vec4(0.0, 1.0, 0.0, 0.0); // born, lasts, kind, angle or width or turn
instance uniform float stand : instance_index(2) = -999.0;
varying vec2 at;
varying float k;
varying float big;
void vertex() {
	at = VERTEX.xz;
	k = how.y > 1e6 ? 0.5 : clamp((now - how.x) / how.y, 0.0, 1.0);
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	big = length(MODEL_MATRIX[0].xyz);
	p.y = max(textureLod(height, (p.xz + 60.5) / 121.0, 0.0).r, stand) + 0.05;
	vec3 to = CAMERA_POSITION_WORLD - p;
	p += to / length(to) * min(0.35, length(to) * 0.03);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
float line_at(float r, float x, float w) { return smoothstep(w, 0.0, abs(r - x)); }
void fragment() {
	float r = length(at);
	float ang = atan(at.x, -at.y);
	float px = 0.09 / big;
	int kind = int(how.z + 0.5);
	float a = 0.0, white = 0.0, cover = 0.45;
	if (kind == 0) { // a wave rolling out
		float x = 1.0 - pow(1.0 - k, 2.6);
		float n = texture(noise, vec2(ang * 0.6, r * 0.6 - k)).r;
		a = smoothstep(x - 0.42, x, r) * (1.0 - smoothstep(x, x + 0.03, r)) * (0.45 + 0.9 * n) * (1.0 - k);
		white = line_at(r, x - 0.01, 0.025);
		cover = 0.85;
	} else if (kind <= 3) { // warnings: 1 round, 2 a fan, 3 a lane
		float edge = 1.0 - r;
		float fill = r;
		if (kind == 2) { edge = min(1.0 - r, (how.w * 0.5 - abs(ang)) * r); }
		if (kind == 3) { edge = min(how.w - abs(at.x), 1.0 - abs(at.y)); fill = 0.5 - at.y * 0.5; }
		if (edge < 0.0) discard;
		float rim = smoothstep(px * 2.4, px * 0.6, edge);
		float full = 1.0 - smoothstep(k - 0.02, k + 0.01, fill);
		float front = line_at(fill, k, px * 3.0 + 0.02) * step(fill, k + 0.02);
		a = max(max(rim, full * 0.78), max(front * 0.95, 0.42)) * smoothstep(0.0, 0.08, k);
		a *= 0.85 + 0.15 * sin(now * 18.0) * step(0.72, k);
		white = rim * 0.10 + front * 0.45 + 0.5 * smoothstep(0.9, 1.0, k);
		cover = 0.9;
	} else if (kind == 4) { // a turning circle of signs
		float t = now * 0.7;
		float in_out = smoothstep(0.0, 0.12, k) * (1.0 - smoothstep(0.85, 1.0, k));
		float c = line_at(r, 0.96, px * 1.4) + line_at(r, 0.86, px) + line_at(r, 0.50, px);
		float s1 = abs(fract((ang + t) / 6.2832 * 24.0) - 0.5);
		c += step(0.88, r) * step(r, 0.945) * step(0.28, s1) * 0.6;
		for (int i = 0; i < 2; i++) {
			float q = ang + (i == 0 ? t : -t);
			float seg = 6.2832 / 3.0;
			float d = r * cos(mod(q + float(i) * seg * 0.5, seg) - seg * 0.5);
			c += line_at(d, 0.43, px) * step(r, 0.87);
		}
		a = clamp(c, 0.0, 1.0) * in_out + (1.0 - smoothstep(0.2, 1.0, r)) * 0.22 * in_out;
		white = clamp(c, 0.0, 1.0) * 0.12;
		cover = 0.8;
	} else if (kind == 5) { // broken, glowing ground
		float n = texture(noise, at * 0.34 + how.x).r;
		float m = texture(noise, at * 0.13 + how.x * 0.7).g;
		float c = smoothstep(0.075, 0.0, abs(n - 0.5)) * (1.0 - smoothstep(0.55, 1.0, r + (m - 0.5) * 0.5));
		a = c * (1.0 - k);
		white = c * (1.0 - smoothstep(0.0, 0.3, k)) * smoothstep(0.30, 0.75, max(col.r, max(col.g, col.b))); // bare earth does not glow
		float soot = (1.0 - smoothstep(0.3, 1.0, r)) * (1.0 - k) * 0.35;
		ALBEDO = mix(col.rgb, vec3(1.0), white * 0.6) * a * 1.35;
		ALPHA = max(a * 0.9, soot);
		a = -1.0;
	} else if (kind == 7) { // a ring to jump over: it is exactly where it hits
		float w = 0.75 / big;
		float b = smoothstep(w * 2.6, 0.0, k - r) * step(r, k);
		float n = texture(noise, vec2(ang * 0.9, k * 2.0)).r;
		a = b * (0.35 + 0.65 * n) + line_at(r, k, w);
		white = line_at(r, k, w * 0.5);
		cover = 0.9;
	} else if (kind == 8) { // paper opening on the ground: a great canopy seen from above, ribs, bands and a scalloped rim
		float x = 1.0 - pow(1.0 - min(k * 1.7, 1.0), 3.2);
		float g = ang / 6.2832 * 12.0 + how.x;
		float b = abs(fract(g) * 2.0 - 1.0);
		float rim = 1.0 - 0.13 * (1.0 - b * b);
		float w = r / max(x * rim, 0.001);
		if (w > 1.0) discard;
		float n = texture(noise, at * 0.42 + how.x).r;
		float left = n + 0.25 - 1.20 * smoothstep(0.28, 0.95, k) + 0.25 * w;
		float torn = smoothstep(0.0, 0.03, left);
		float burn = smoothstep(0.13, 0.02, left) * smoothstep(0.28, 0.40, k);  // it goes off in light, not in rags
		float ribs = smoothstep(0.93 - 0.05 / max(r, 0.08), 0.985, b) * step(0.06, w);
		float band = smoothstep(0.03, 0.015, abs(w - 0.80)) + 0.7 * smoothstep(0.02, 0.01, abs(w - 0.70));
		float line = smoothstep(0.945, 0.955, w);
		a = (0.50 + 0.38 * smoothstep(0.1, 1.0, w)) * torn;
		a = max(a, max(max(line, band * 0.9), ribs * 0.8) * torn) * (1.0 - smoothstep(0.85, 1.0, k));
		vec3 c = mix(col.rgb * col.rgb, col.rgb * 1.05, 0.40 + 0.6 * w);
		c = mix(c, vec3(1.0, 0.82, 0.42), clamp(band, 0.0, 1.0));
		c = mix(c, col.rgb * col.rgb * 0.45, ribs * 0.7);
		c = mix(c, vec3(1.15, 1.0, 0.62), burn * 0.9);
		a = max(a, burn * torn);
		c = mix(c, vec3(1.25), max(line, exp(-k * 14.0)));
		ALBEDO = c * a * col.a;
		ALPHA = a * 0.9 * col.a;
		a = -1.0;
	} else if (kind == 9) { // drawn in: arms of a whirl that close on the middle
		float in_out = smoothstep(0.0, 0.18, k) * (1.0 - smoothstep(0.65, 1.0, k));
		float n = texture(noise, vec2(ang * 0.32, r * 0.5 + k * 0.7)).r;
		float arm = sin(ang * 4.0 + log(r + 0.08) * 6.0 + now * 11.0) * 0.5 + 0.5;
		a = smoothstep(0.35 + 0.4 * n, 1.0, arm) * smoothstep(1.0, 0.75, r) * smoothstep(0.02, 0.25, r) * 0.95 * in_out;
		float x = 1.0 - k * k;
		white = line_at(r, x * 0.98, 0.022) * 0.8 * in_out;
		a = max(a, white);
		cover = 0.8;
	} else if (kind == 10) { // a flower of light, as large as a house: eight petals over eight, opening
		float x = 1.0 - pow(1.0 - min(k * 2.0, 1.0), 3.5);
		float turn = ang + how.w + (1.0 - x) * 1.6;
		float n = texture(noise, at * 0.36 + how.x).r;
		float left = n + 0.30 - 1.30 * smoothstep(0.42, 0.98, k) + 0.18 * r;
		float torn = smoothstep(0.0, 0.04, left);
		float burn = smoothstep(0.14, 0.02, left) * smoothstep(0.42, 0.55, k);
		vec3 c = vec3(0.0);
		for (int i = 0; i < 2; i++) {
			float g = turn / 6.2832 * 8.0 + (i == 0 ? 0.5 : 0.0);
			float b = abs(fract(g) * 2.0 - 1.0);
			float rim = x * (i == 0 ? 1.0 : 0.82) * (0.50 + 0.50 * pow(max(1.0 - b * b, 0.0), 0.55));
			float w = r / max(rim, 0.001);
			if (w < 1.0) {
				float vein = smoothstep(0.10, 0.02, b) * 0.35 + smoothstep(0.05, 0.02, abs(b - 0.36 * w)) * 0.18;
				vec3 q = mix(vec3(1.0, 0.93, 0.62), col.rgb, smoothstep(0.12, 0.85, w));
				q = mix(q, vec3(1.0, 0.98, 0.90), smoothstep(0.93, 0.96, w) * 0.9 + vein * 0.6);
				c = i == 0 ? q * 0.86 : q;
				a = max(a, (0.50 + 0.36 * w + smoothstep(0.92, 0.96, w) * 0.4 + vein) * torn);
			}
		}
		float heart = r / max(0.17 * x, 0.001);
		if (heart < 1.0) { c = mix(vec3(1.0, 0.90, 0.40), vec3(1.0, 0.62, 0.18), step(0.5, fract(heart * 3.0)) * 0.6); a = torn; }
		if (a <= 0.0) discard;
		a = min(a, 1.0) * (1.0 - smoothstep(0.90, 1.0, k));
		c = mix(c, vec3(1.2, 1.1, 0.75), burn * 0.9);
		c = mix(c, vec3(1.25), exp(-k * 12.0));
		ALBEDO = c * a * col.a;
		ALPHA = a * 0.88 * col.a;
		a = -1.0;
	} else if (kind == 11) { // the ground of a shelter: it stays, and turns slowly
		float age = now - how.x;
		float in_out = smoothstep(0.0, 0.35, age) * (1.0 - smoothstep(how.y - 0.5, how.y, age));
		float g = (ang + now * 0.18) / 6.2832 * 8.0;
		float b = abs(fract(g) * 2.0 - 1.0);
		float rim = 1.0 - 0.07 * (1.0 - b * b);
		float w = r / rim;
		if (w > 1.0) discard;
		float rib = smoothstep(0.97, 0.995, b) * step(0.1, w);
		float roll = line_at(fract(w - age * 0.5), 0.5, 0.05) * 0.25;
		a = (0.20 + 0.12 * w + roll + rib * 0.35 + smoothstep(0.955, 0.965, w) + smoothstep(0.025, 0.012, abs(w - 0.90)) * 0.7) * in_out;
		white = smoothstep(0.955, 0.965, w) * 0.6;
		cover = 0.75;
	} else if (kind == 12) { // a puddle: it lies where a rainbow burst, and rings run over it
		float age = now - how.x;
		float in_out = smoothstep(0.0, 0.30, age) * (1.0 - smoothstep(how.y - 0.9, how.y, age));
		float edge = (0.86 + 0.07 * sin(ang * 3.0 + how.w) + 0.05 * sin(ang * 5.0 - how.w * 2.0)) * mix(0.35, 1.0, in_out);
		float w = r / edge;
		if (w > 1.0) discard;
		float rings = 0.0;
		for (int i = 0; i < 3; i++) {
			float beat = now * 0.55 + float(i) * 0.37;
			float turn = floor(beat) * 2.4 + float(i) * 2.1 + how.w;
			float out_ = fract(beat);
			rings += smoothstep(0.03, 0.0, abs(length(at - vec2(cos(turn), sin(turn)) * 0.42) - out_ * 0.5)) * (1.0 - out_);
		}
		float gloss = smoothstep(0.10, 0.0, abs(at.x * 0.8 + at.y * 0.6 + 0.22 + 0.04 * sin(at.y * 9.0 + now))) * smoothstep(0.95, 0.6, w);
		a = (0.52 + 0.20 * w + rings * 0.5 + gloss * 0.35 + smoothstep(0.90, 0.97, w) * 0.4) * in_out;
		white = rings * 0.7 + gloss * 0.6 + smoothstep(0.90, 0.97, w) * 0.7;
		cover = 0.70;
	} else { // 6: who is aimed at
		float s = abs(fract((ang + now * 1.2) / 6.2832 * 4.0) - 0.5);
		a = line_at(r, 0.9, px * 1.6 + 0.02) * step(0.16, s) + line_at(r, 0.74, px * 0.8) * 0.5;
		white = 0.25;
	}
	if (a >= 0.0) {
		a *= col.a;
		vec3 deep = kind == 0 || kind == 4 ? mix(col.rgb * col.rgb, col.rgb, 0.45) : col.rgb;
		ALBEDO = mix(deep, vec3(1.0), clamp(white, 0.0, 1.0)) * a * 1.15;
		ALPHA = clamp(a, 0.0, 1.0) * cover;
	}
}

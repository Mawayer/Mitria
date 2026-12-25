// The same paper light as trail.gdshader for what no arm swings: a thrown umbrella's saw, a blade of water, the
// boss's claws. A flat crescent, UV.x along it, UV.y from its middle to its rim.
shader_type spatial;
render_mode unshaded, cull_disabled, blend_premul_alpha, depth_draw_never, shadows_disabled;
global uniform float now;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float rib = 0.36;
instance uniform vec4 col : source_color, instance_index(0) = vec4(1.0);
instance uniform vec4 how : instance_index(1) = vec4(0.0, 0.3, 2.4, 0.5); // born, lasts, arc, thickness
varying float k;
varying float u;
varying float v;
void vertex() {
	u = UV.x;
	v = UV.y;
	k = clamp((now - how.x) / how.y, 0.0, 1.0);
	float a = (u - 0.5) * how.z;
	float e = abs(u * 2.0 - 1.0);
	float r = mix(1.0 - how.w * (1.0 - e * e * e), 1.0, v) * mix(0.90, 1.06, k);
	VERTEX = vec3(sin(a) * r, 0.0, -cos(a) * r);
}
void fragment() {
	float past = max(v - 0.6, 0.0) / 0.4;
	float age = k * 1.55 - u * 0.62 - 0.10 * past * past;
	if (age < 0.0) discard;
	float x = u * how.z / rib;
	float b = abs(fract(x) * 2.0 - 1.0);
	float edge = 1.0 - 0.10 * (1.0 - b * b);
	float inner = 0.85 * smoothstep(0.15, 0.95, age);
	float w = (v - inner) / max(edge - inner, 0.02);
	if (w < 0.0 || w > 1.0) discard;
	float n = texture(noise, vec2(u * how.z * 0.16 + how.x, v * 0.6 + how.x * 3.0)).r;
	float torn = smoothstep(0.0, 0.12, n + 0.50 * w + 0.22 - 1.15 * smoothstep(0.25, 1.0, age));
	float hot = exp(-age * 16.0);
	float rim = smoothstep(0.88, 0.91, w);
	float ribs = smoothstep(0.90 - fwidth(x) * 1.5, 0.965, b) * smoothstep(0.05, 0.3, w) * (1.0 - rim);
	float body = mix(mix(0.10, 0.82, smoothstep(0.05, 0.90, w)), 1.0, 0.5 * ribs);
	float a = max(max(body, rim), hot) * torn * (1.0 - smoothstep(0.80, 1.0, age));
	vec3 deep = col.rgb * mix(col.rgb, vec3(0.62, 0.62, 0.86), 0.55);
	vec3 c = mix(deep, col.rgb * 1.10, smoothstep(0.10, 0.85, w + 0.16 * b));
	c = mix(c, deep * 0.80, ribs * 0.75);
	c = mix(c, vec3(1.30), clamp(rim * (1.0 - 0.4 * k) + hot, 0.0, 1.0));
	ALBEDO = c * a * col.a;
	ALPHA = a * 0.94 * col.a;
}

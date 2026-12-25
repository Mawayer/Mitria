// What an umbrella's edge paints in the air: a slice of its own paper. The mesh is the path itself (UV.x the time
// along it, UV.y from the grip to past the tip, UV2.x radians swept), so the light always sits on the blade.
// Each bit of it ages by itself: white where the blade is, ribbed paper with a scalloped rim behind it, then only
// the rim, torn like a dry brush.
shader_type spatial;
render_mode unshaded, cull_disabled, blend_premul_alpha, depth_draw_never, shadows_disabled;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float rib = 0.36;  // radians from one rib to the next
instance uniform vec4 col : source_color, instance_index(0) = vec4(1.0);
instance uniform vec4 how : instance_index(1) = vec4(0.0, 0.1, 0.2, 0.0); // seconds since it began, how long the swing is, how long a bit stays, seed
varying float born;
varying float arc;
varying float v;
varying float u;

void vertex() {
	u = UV.x;
	v = UV.y;
	arc = UV2.x;
	born = how.x - UV.x * how.y;
	float k = clamp(born / how.z, 0.0, 1.0);
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	float edge_on = 1.0 - abs(dot(TANGENT, normalize(eye - VERTEX)));
	VERTEX += TANGENT * UV2.y * mix(0.50, 1.20, edge_on * edge_on);
	VERTEX += NORMAL * 0.20 * k * k * v;
}

void fragment() {
	// the light runs ahead at the tip of the steel and hangs back beyond it: a pointed front, not a cut-off one
	float past = max(v - 0.70, 0.0) / 0.30;
	float age = born - 0.020 * past * past - 0.010 * (1.0 - smoothstep(0.0, 0.5, v));
	if (age < 0.0) discard;
	float k = clamp(age / how.z, 0.0, 1.0);
	float x = arc / rib + how.w;
	float b = abs(fract(x) * 2.0 - 1.0);                      // 1 on a rib, 0 between two
	float edge = 1.0 - 0.085 * (1.0 - b * b) * smoothstep(0.0, 0.25, k + 0.12);
	float starts = max(1.0 - smoothstep(0.0, 0.28, u), smoothstep(0.86, 1.0, u) * 0.9); // thin where the swing begins and ends
	float inner = mix(0.04, 0.90, clamp(smoothstep(0.10, 0.95, k) + starts, 0.0, 1.0));
	float w = (v - inner) / max(edge - inner, 0.02);
	if (w < 0.0 || w > 1.0) discard;
	float n = texture(noise, vec2(arc * 0.13 + how.w, v * 0.9 + how.w * 3.0)).r;
	float n2 = texture(noise, vec2(arc * 0.5 + how.w * 5.0, v * 0.25)).r;
	float torn = smoothstep(0.0, 0.10, mix(n, n2, 0.4) + 0.50 * w + 0.22 - 1.15 * smoothstep(0.25, 1.0, k));
	float px = fwidth(w) * 1.2;
	float hot = exp(-age * 95.0);                              // where the blade is right now
	float rim = smoothstep(0.915 - px, 0.93, w);
	float ribs = smoothstep(0.90 - fwidth(x) * 1.5, 0.965, b) * smoothstep(0.05, 0.3, w) * (1.0 - rim);
	float body = mix(0.10, 0.80, smoothstep(0.05, 0.90, w));
	body = mix(body, 1.0, 0.5 * ribs);
	float a = max(max(body, rim), hot * smoothstep(0.0, 0.2, w)) * torn * (1.0 - smoothstep(1.0 - px, 1.0, w));
	a *= 1.0 - smoothstep(0.80, 1.0, k);
	vec3 deep = col.rgb * mix(col.rgb, vec3(0.62, 0.62, 0.86), 0.55);
	vec3 c = mix(deep, col.rgb * 1.10, smoothstep(0.10, 0.85, w + 0.16 * b));
	c = mix(c, deep * 0.80, ribs * 0.75);
	c = mix(c, vec3(1.30), clamp(rim * (1.0 - 0.4 * k) + hot, 0.0, 1.0));
	ALBEDO = c * a * col.a;
	ALPHA = a * 0.94 * col.a;
}

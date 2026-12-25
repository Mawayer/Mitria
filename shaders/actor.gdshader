// People and monsters: a warm sunlit side, a cool shaded side, a soft rim. flash = struck, dissolve = dying,
// glow = a buff or a wind-up, veil = too near the camera.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
#include "res://shaders/air.gdshaderinc"
uniform sampler2D albedo : source_color, filter_linear_mipmap, hint_default_white;
uniform sampler2D paint_a : source_color, filter_linear_mipmap, hint_default_transparent;
uniform sampler2D paint_b : source_color, filter_linear_mipmap, hint_default_transparent;
uniform vec4 tint = vec4(1.0);
uniform float marked = 0.0; // the hero: UV2.x marks his skin, UV2.y his hair
uniform float shine = 0.0;
uniform float cloudy = 0.0; // the drummer: his anger lights him from inside
instance uniform vec4 glow : source_color, instance_index(0) = vec4(0.0);
instance uniform float flash : instance_index(1) = 0.0;
instance uniform float dissolve : instance_index(2) = 0.0;
instance uniform float veil : instance_index(3) = 0.0;
varying vec3 pos;
varying vec3 nrm;

float grain(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(12.98, 78.23)), dot(i + vec2(1.0, 0.0), vec2(12.98, 78.23)), dot(i + vec2(0.0, 1.0), vec2(12.98, 78.23)), dot(i + 1.0, vec2(12.98, 78.23)))) * 43758.5);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (veil > 0.0) {
		vec2 q = mod(floor(FRAGCOORD.xy), 4.0);
		if (fract((q.x * 4.0 + q.y * 7.0 + q.x * q.y * 3.0) / 16.0) < veil) discard;
	}
	vec3 base = texture(albedo, UV).rgb * tint.rgb;
	vec4 a = texture(paint_a, UV);
	vec4 b = texture(paint_b, UV);
	base = mix(mix(base, a.rgb, a.a), b.rgb, b.a);
	vec2 mark = UV2 * marked;
	vec3 n = normalize(nrm);
	vec3 look = normalize(CAMERA_POSITION_WORLD - pos);
	float v = dot(n, SUN);
	float lit = smoothstep(0.0, 0.16, v);
	vec3 shade = vec3(0.62, 0.66, 0.88) * (1.0 + 0.10 * n.y);
	shade = mix(shade, vec3(0.90, 0.80, 0.82), mark.x);
	shade = mix(shade, vec3(0.80, 0.82, 0.96), mark.y);
	if (cloudy > 0.5) { // the drummer: a grey cloud, not a blue one
		float g = dot(base, vec3(0.34, 0.42, 0.24));
		base = mix(base, vec3(g) * vec3(0.96, 1.0, 1.10), 0.72) * mix(0.74, 0.60, storm_now);
		shade = vec3(0.70, 0.73, 0.84) * (1.0 + 0.24 * n.y);
	}
	vec3 c = base * mix(shade, vec3(1.10, 1.03, 0.94), lit);
	c += base * smoothstep(0.62, 0.74, v) * 0.08;
	c += base * shine * pow(max(dot(reflect(-look, n), SUN), 0.0), 14.0) * 1.4;
	float edge = 1.0 - clamp(dot(n, look), 0.0, 1.0);
	c += vec3(1.0, 0.86, 0.84) * pow(edge, 3.0) * mix(0.10, 0.42, lit) * (1.0 - 0.7 * mark.x);
	c = mix(c, glow.rgb * 1.5, clamp(pow(edge, 1.6) * 1.2 + 0.12, 0.0, 1.0) * glow.a);
	c = mix(c, vec3(1.25, 1.15, 1.05), clamp(flash * (0.30 + 0.9 * edge), 0.0, 1.0));
	if (dissolve > 0.0) {
		float g = grain(UV * 26.0) * 0.6 + grain(UV * 71.0) * 0.4;
		float k = dissolve * 1.12;
		if (g < k) discard;
		c = mix(vec3(2.0, 1.1, 0.7), c, smoothstep(0.0, 0.12, g - k));
	}
	ALBEDO = air(c, pos, CAMERA_POSITION_WORLD);
}

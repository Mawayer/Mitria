// The dome: a clear blue day with painted clouds, or a slate one with a single hole of gold; and the rainbow.
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/air.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float rainbow = 0.0;
uniform float bolt = 0.0;
varying vec3 dir;
void vertex() {
	dir = VERTEX;
	POSITION = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * VERTEX, 1.0);
}
vec3 hue(float h) { return clamp(abs(fract(h + vec3(0.0, 0.667, 0.333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }
void fragment() {
	vec3 d = normalize(dir);
	float h = d.y;
	vec3 fair = mix(horizon(d), vec3(0.235, 0.565, 0.945), pow(smoothstep(-0.02, 0.50, h), 0.70));
	fair = mix(fair, vec3(0.10, 0.36, 0.84), smoothstep(0.35, 1.0, h));
	vec3 foul = mix(horizon(d), vec3(0.155, 0.225, 0.345), pow(smoothstep(-0.05, 0.42, h), 0.65));
	vec3 c = mix(fair, foul, storm_now);
	c = mix(c, mood.rgb * mix(1.0, 0.62, storm_now) * mix(1.0, 0.70, smoothstep(0.0, 0.8, h)), max(mood.a - 0.35, 0.0) * 2.0);
	float s = max(dot(d, SUN), 0.0);
	c += vec3(1.0, 0.86, 0.58) * (pow(s, 6.0) * mix(0.22, 0.10, storm_now) + pow(s, 40.0) * mix(0.55, 0.30, storm_now));
	if (h > 0.01) {
		vec2 q = d.xz / (h + 0.20);
		float a = texture(noise, q * 0.080 + TIME * 0.0016).r;
		float b = texture(noise, q * 0.21 - TIME * 0.0022).g;
		float k = a * 0.72 + b * 0.36;
		float edge = smoothstep(mix(0.60, 0.40, storm_now), mix(0.67, 0.62, storm_now), k) * smoothstep(0.01, 0.13, h);
		float body = smoothstep(0.56, 0.86, k + 0.13 * texture(noise, q * 0.21 + SUN.xz * 0.06 - TIME * 0.0022).g);
		vec3 day = mix(vec3(1.08, 1.06, 1.04), vec3(0.74, 0.84, 0.97), body * 0.8);
		vec3 dusk = mix(vec3(0.46, 0.53, 0.62), vec3(0.18, 0.235, 0.33), body);
		dusk += vec3(0.9, 0.66, 0.34) * pow(s, 7.0) * (1.0 - body * 0.6);
		c = mix(c, mix(day, dusk, storm_now), edge * 0.92 * (1.0 - 1.6 * max(mood.a - 0.35, 0.0)));
	}
	if (rainbow > 0.01) {
		vec3 heart = normalize(vec3(0.42, -0.16, -1.0));
		float r = acos(clamp(dot(d, heart), -1.0, 1.0));
		float t = (r - 0.585) / 0.085;
		float on = smoothstep(0.0, 0.16, t) * smoothstep(1.0, 0.84, t) * smoothstep(-0.03, 0.12, h);
		c = mix(c, c * 0.55 + hue(0.78 - t * 0.78) * 0.62, on * 0.70 * rainbow);
	}
	c += vec3(0.65, 0.70, 0.85) * bolt * (0.4 + 0.6 * smoothstep(0.7, 0.0, h));
	ALBEDO = c;
}

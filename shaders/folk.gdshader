// The townspeople: the heroes' light on models whose cloth, hair and nets are single sheets, so both sides are drawn.
// What they work with takes its colours from a strip of swatches; the flames in it shine by themselves.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/air.gdshaderinc"
uniform sampler2D albedo : source_color, filter_linear_mipmap;
uniform float strip = 0.90625; // the swatches start here in the picture (0: it is all swatches)
varying vec3 pos;
varying vec3 nrm;
void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec4 t = texture(albedo, UV);
	if (t.a < 0.4 || in_the_way(pos, CAMERA_POSITION_WORLD, FRAGCOORD.xy)) discard;
	float cell = floor(UV.x * 16.0);
	float hot = step(strip, UV.y) * (float(cell == 4.0) + float(cell == 13.0) + float(cell == 12.0 && strip > 0.0));
	vec3 n = normalize(nrm) * (FRONT_FACING ? 1.0 : -1.0);
	vec3 see = normalize(CAMERA_POSITION_WORLD - pos);
	float v = dot(n, SUN);
	float lit = smoothstep(0.0, 0.16, v) * (1.0 - 0.45 * storm_now);
	vec3 shade = mix(vec3(0.62, 0.66, 0.88), vec3(0.90, 0.80, 0.80), 0.35) * (1.0 + 0.10 * n.y);
	vec3 c = t.rgb * mix(shade, vec3(1.10, 1.03, 0.94), lit);
	c += t.rgb * smoothstep(0.62, 0.74, v) * 0.08;
	float edge = 1.0 - clamp(dot(n, see), 0.0, 1.0);
	c += vec3(1.0, 0.86, 0.84) * pow(edge, 3.0) * mix(0.08, 0.32, lit);
	c = air(c, pos, CAMERA_POSITION_WORLD);
	ALBEDO = mix(c, t.rgb * (1.15 + 0.10 * sin(TIME * 7.0 + UV.y * 90.0)), hot);
}

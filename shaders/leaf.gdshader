// Clouds of leaf cards, lit as one soft body, moving with the wind. INSTANCE_CUSTOM.r shifts each tree's colour a little.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/air.gdshaderinc"
uniform sampler2D leaves : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 deep : source_color = vec3(0.6, 0.2, 0.4);
uniform vec3 full : source_color = vec3(1.0, 0.6, 0.8);
uniform vec3 other : source_color = vec3(1.0, 0.85, 0.9);
uniform float sway = 1.0;
varying vec3 pos;
varying vec3 nrm;
varying float tone;
varying float kind;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	tone = COLOR.r * 1.25;
	kind = INSTANCE_CUSTOM.r;
	float t = TIME * 1.3 + pos.x * 0.35 + pos.z * 0.27;
	vec3 off = vec3(sin(t) + 0.5 * sin(t * 2.7 + pos.y), 0.4 * sin(t * 1.7 + 1.0), cos(t * 0.8) + 0.4 * sin(t * 3.1)) * 0.075 * sway;
	pos += off;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(pos, 1.0);
}

void fragment() {
	vec4 t = texture(leaves, UV);
	if (t.a < 0.42 || in_the_way(pos, CAMERA_POSITION_WORLD, FRAGCOORD.xy)) discard;
	float v = dot(normalize(nrm), SUN);
	float sun = smoothstep(-0.25, 0.75, v);
	vec3 tint = mix(full, other, clamp(kind * 0.8 + (t.r - 0.75) * 1.2, 0.0, 1.0));
	vec3 c = mix(deep, tint, clamp(tone * (0.35 + 0.75 * t.r) * (0.45 + 0.75 * sun), 0.0, 1.0));
	c *= mix(vec3(0.90, 0.80, 0.97), SUNLIT, sun);
	// the light through the leaves, looking into the sun
	c += tint * pow(max(dot(normalize(pos - CAMERA_POSITION_WORLD), SUN), 0.0), 3.0) * 0.35;
	ALBEDO = air(c, pos, CAMERA_POSITION_WORLD);
}

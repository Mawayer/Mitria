// The meadow, as every shader that touches it sees it: how high, how sunny, how much in bloom, what colour.
uniform sampler2D height : filter_linear, repeat_disable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D plot : filter_linear, repeat_disable;  // r: sun, g: grass, b: bare earth, a: laid with stone
uniform sampler2D bloom : filter_linear, repeat_disable; // where an umbrella has opened
uniform vec3 turf_tint : source_color = vec3(1.0);
vec2 land_uv(vec2 p) { return (p + 60.5) / 121.0; }
float land_h(vec2 p) { return textureLod(height, land_uv(p), 0.0).r; }
float cloud_shade(vec2 p) {
	float n = textureLod(noise, p * 0.0062 + TIME * vec2(0.0035, 0.0021), 1.0).r;
	return smoothstep(0.40, 0.62, n);
}
vec3 turf(vec2 p, float lod) {
	vec3 wide = textureLod(noise, p * 0.021, lod).rgb;
	vec3 mid = textureLod(noise, p * 0.085 + 0.3, lod).rgb;
	vec3 c = mix(vec3(0.150, 0.330, 0.085), vec3(0.330, 0.560, 0.115), smoothstep(0.30, 0.68, wide.g));
	c = mix(c, vec3(0.500, 0.660, 0.150), smoothstep(0.50, 0.78, mid.r) * 0.62);
	c = mix(c, vec3(0.085, 0.255, 0.105), smoothstep(0.52, 0.30, mid.g) * 0.35);
	return c * turf_tint;
}

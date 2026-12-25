// The meadow and the cliffs under it, painted from noise: no picture to load, sharp at any distance.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
#include "res://shaders/air.gdshaderinc"
#include "res://shaders/land.gdshaderinc"
varying vec3 pos;
varying vec3 nrm;
void vertex() { pos = VERTEX; nrm = NORMAL; }
void fragment() {
	vec3 n = normalize(nrm);
	vec3 pl = texture(plot, land_uv(pos.xz)).rgb;
	float bl = texture(bloom, land_uv(pos.xz)).r;
	vec3 fine = texture(noise, pos.xz * 0.31).rgb;
	vec3 brush = texture(noise, vec2(pos.x * 0.16 + pos.z * 0.05, pos.z * 0.5)).rgb;
	vec3 grass = turf(pos.xz, 0.0) * (0.86 + 0.22 * fine.g + 0.12 * brush.r);
	grass = mix(grass, grass * vec3(1.16, 1.14, 0.86) + vec3(0.03, 0.035, 0.0), bl);
	vec3 earth = mix(vec3(0.44, 0.31, 0.17), vec3(0.62, 0.47, 0.27), fine.r * 0.7 + brush.g * 0.4);
	vec3 top = mix(grass, earth, smoothstep(0.42, 0.60, pl.b + (fine.g - 0.5) * 0.30));
	float steep = smoothstep(0.80, 0.62, n.y + (fine.r - 0.5) * 0.12);
	float side = abs(n.x) > abs(n.z) ? pos.z : pos.x;
	vec3 r1 = texture(noise, vec2(side * 0.05, pos.y * 0.09)).rgb;
	float bed = sin(pos.y * 1.5 + r1.r * 7.0);
	vec3 rock = mix(vec3(0.33, 0.26, 0.24), vec3(0.66, 0.55, 0.45), clamp(0.45 + 0.28 * bed + 0.9 * (r1.g - 0.5), 0.0, 1.0));
	vec3 base = mix(top, rock, steep);
	float sun = smoothstep(0.02, 0.45, dot(n, SUN)) * pl.r * mix(0.62, 1.0, cloud_shade(pos.xz));
	sun *= 1.0 - 0.45 * storm_now;
	ALBEDO = air(base * mix(SHADE * 1.05, SUNLIT * 1.12, sun), pos, CAMERA_POSITION_WORLD);
}

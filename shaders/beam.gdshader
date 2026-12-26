// A standing column of light: loot, a new level, a gate, an updraft.
shader_type spatial;
render_mode unshaded, cull_disabled, blend_premul_alpha, depth_draw_never, shadows_disabled;
global uniform float now;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
instance uniform vec4 col : source_color, instance_index(0) = vec4(1.0);
instance uniform vec4 how : instance_index(1) = vec4(0.0, 1.0, 0.0, 1.0); // born, lasts (0 = stays), kind (1 an updraft, 2 falls from the sky, 3 swells until it strikes), strength
varying vec2 uv;
varying vec3 pos;
varying vec3 nrm;
void vertex() {
	uv = UV;
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nrm = normalize((MODEL_MATRIX * vec4(NORMAL.x, 0.0, NORMAL.z, 0.0)).xyz);
}
void fragment() {
	float k = how.y > 0.0 ? clamp((now - how.x) / how.y, 0.0, 1.0) : 0.0;
	float life = how.y > 0.0 ? smoothstep(0.0, 0.08, k) * (1.0 - smoothstep(0.35, 1.0, k)) : smoothstep(0.0, 0.5, now - how.x);
	if (how.z > 2.5) life = k * k * step(k, 0.99);
	vec3 look = normalize(CAMERA_POSITION_WORLD - pos);
	float face = abs(dot(normalize(nrm), normalize(vec3(look.x, 0.0, look.z))));
	float n = texture(noise, vec2(uv.x * 2.0, uv.y * 0.8 + now * (how.z > 0.5 && how.z < 1.5 ? 0.55 : 0.30))).r;
	float up = 1.0 - uv.y;
	float a;
	if (how.z > 0.5 && how.z < 1.5) {
		a = smoothstep(0.50, 0.80, n) * smoothstep(0.05, 0.6, face) * smoothstep(0.0, 0.08, up) * (1.0 - smoothstep(0.45, 1.0, up)) * 0.34;
		a *= smoothstep(1.5, 9.0, distance(CAMERA_POSITION_WORLD, pos));
	} else {
		a = pow(face, 3.0) * pow(1.0 - up, 1.3) * (0.72 + 0.5 * n);
		if (how.z > 1.5 && how.z < 2.5) a *= smoothstep(-0.12, 0.0, up - 1.0 + k * 9.0);
	}
	a *= life * how.w;
	ALBEDO = mix(col.rgb, vec3(1.0), clamp(a * a * 0.45, 0.0, 1.0)) * a * 1.15 * col.a;
	ALPHA = clamp(a * 0.85, 0.0, 1.0) * col.a;
}

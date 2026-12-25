// Rain all round the camera: like the grass, each drop finds its own spot in the world. In sunshine it sparkles.
shader_type spatial;
render_mode unshaded, cull_disabled, blend_premul_alpha, depth_draw_never, shadows_disabled;
global uniform float now;
global uniform float storm_now;
uniform vec3 eye = vec3(0.0);
uniform float much = 0.4;
uniform float span = 26.0;
varying vec2 at;
varying float a;
void vertex() {
	float seed = INSTANCE_CUSTOM.r;
	vec3 fall = normalize(vec3(-0.16 - 0.10 * storm_now, -1.0, 0.06));
	float speed = mix(15.0, 24.0, storm_now) * (0.8 + 0.4 * seed);
	vec3 p = MODEL_MATRIX[3].xyz + fall * now * speed;
	p += floor((eye - p) / span + 0.5) * span;
	vec3 to = p - eye;
	float d = length(to);
	vec3 side = normalize(cross(fall, to));
	p += side * VERTEX.x * 0.011 * (0.7 + d * 0.07) + fall * VERTEX.y * mix(0.30, 0.52, storm_now) * (0.7 + 0.6 * seed);
	at = VERTEX.xy;
	a = step(seed, much) * smoothstep(1.2, 3.5, d) * smoothstep(span * 0.5, span * 0.3, d);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
	if (a < 0.01) POSITION = vec4(2.0, 2.0, 2.0, 1.0);
}
void fragment() {
	float k = a * (1.0 - abs(at.y)) * mix(0.52, 0.40, storm_now);
	ALBEDO = mix(vec3(1.0, 0.99, 0.95), vec3(0.72, 0.82, 0.94), storm_now) * k;
	ALPHA = k * 0.55;
}

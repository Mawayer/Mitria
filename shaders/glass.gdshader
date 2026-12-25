// The edge of the view: streaks when you are fast, red when you are hurt, dark when you have fallen.
shader_type canvas_item;
uniform float speed = 0.0;
uniform float hurt = 0.0;
uniform float dark = 0.0;
uniform float t = 0.0;
float h1(float x) { return fract(sin(x * 127.1) * 43758.5); }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(1.78, 1.0);
	float r = length(p);
	float edge = smoothstep(0.45, 1.05, r);
	vec4 c = vec4(0.0);
	if (speed > 0.02) {
		float a = atan(p.y, p.x) / 6.2832 * 90.0;
		float i = floor(a);
		float s = h1(i + floor(t * 14.0) * 7.0);
		float w = smoothstep(0.5, 0.1, abs(fract(a) - 0.5));
		float l = step(0.80, s) * w * smoothstep(0.48 + 0.4 * h1(i * 3.0 + floor(t * 14.0)), 1.02, r);
		c = vec4(vec3(1.0), l * speed * 0.42);
	}
	c = mix(c, vec4(0.78, 0.07, 0.10, 1.0), edge * clamp(hurt, 0.0, 1.0) * 0.72);
	c.rgb = mix(c.rgb, vec3(0.06, 0.02, 0.10), dark);
	c.a = max(c.a, dark);
	COLOR = c;
}

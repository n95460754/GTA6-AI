shader_type canvas_item;
// Darker corners and fine film grain, blended over the picture without reading it back.
uniform float corner = 0.42;
uniform float grain = 0.035;
float h(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void fragment() {
	vec2 d = (UV - 0.5) * vec2(1.15, 1.0);
	float v = smoothstep(0.32, 0.86, length(d)) * corner;
	float g = (h(FRAGCOORD.xy * 0.731 + fract(floor(TIME * 24.0) * 0.137) * 61.0) - 0.5) * 2.0 * grain;
	COLOR = vec4(vec3(step(0.0, g) * (1.0 - v)), clamp(v + abs(g), 0.0, 1.0));
}

shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// Two round instruments: engine speed on the left, road speed on the right.
uniform float rpm = 0.0;      // 0..1
uniform float speed = 0.0;    // 0..1
uniform float warn = 0.8;     // start of the red zone
uniform float health = 1.0;
uniform float glow = 0.6;
const float A0 = 3.93;
const float SPAN = 4.71;
vec3 dial(vec2 p, float v, float red, vec2 px) {
	float r = length(p);
	float a = mod(A0 - atan(p.y, p.x), 6.28318);
	vec3 c = vec3(0.012, 0.014, 0.018) * step(r, 0.98);
	float w = fwidth(r) * 1.2;
	if (a < SPAN + 0.02) {
		float t = a / SPAN;
		float maj = abs(fract(t * 8.0 + 0.5) - 0.5) / 8.0 * SPAN * r;
		float mn = abs(fract(t * 40.0 + 0.5) - 0.5) / 40.0 * SPAN * r;
		float tick = (1.0 - smoothstep(0.022, 0.022 + w, maj)) * step(0.70, r) * step(r, 0.92) + 0.6 * (1.0 - smoothstep(0.009, 0.009 + w, mn)) * step(0.82, r) * step(r, 0.92);
		c += tick * (t > red ? vec3(1.0, 0.10, 0.05) : vec3(0.95, 0.90, 0.80));
		c += (1.0 - smoothstep(0.03, 0.03 + w, abs(r - 0.955))) * (t > red ? vec3(0.9, 0.08, 0.04) : vec3(0.16, 0.20, 0.22));
	}
	float na = A0 - clamp(v, 0.0, 1.0) * SPAN;
	vec2 n = vec2(cos(na), sin(na));
	float along = dot(p, n);
	float side = abs(dot(p, vec2(-n.y, n.x)));
	float needle = (1.0 - smoothstep(0.030, 0.035 + w, side + along * 0.012)) * step(-0.12, along) * step(along, 0.84);
	c = mix(c, vec3(1.0, 0.32, 0.10) * 1.5, needle);
	return mix(c, vec3(0.05), (1.0 - smoothstep(0.12, 0.12 + w, r)));
}
void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.55, -1.0) * 2.06;
	vec3 c = vec3(0.004);
	c += dial(q + vec2(1.45, 0.0), rpm, warn, q);
	c += dial(q - vec2(1.45, 0.0), speed, 2.0, q);
	vec2 b = q + vec2(0.0, 0.72);
	if (abs(b.x) < 0.34 && abs(b.y) < 0.05) c = (b.x / 0.68 + 0.5 < health) ? (health > 0.4 ? vec3(0.1, 0.7, 0.62) : vec3(1.0, 0.25, 0.1)) : vec3(0.05);
	ALBEDO = c * glow;
}

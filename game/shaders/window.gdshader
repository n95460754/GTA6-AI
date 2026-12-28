shader_type spatial;
// Glass with ray-traced fake rooms behind it (interior mapping). UV is measured in rooms.
global uniform float night;
uniform vec3 room = vec3(3.2, 3.1, 4.2);
uniform float shop = 0.0;
uniform float glass_rough = 0.04;
varying float seed;
void vertex() { seed = COLOR.a; }
float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec3 v = normalize(VERTEX);
	vec3 n = normalize(NORMAL), t = normalize(TANGENT), b = normalize(BINORMAL);
	vec3 d = vec3(dot(v, t) / room.x, dot(v, b) / room.y, -dot(v, n) / room.z);
	vec2 id = floor(UV) + floor(seed * 97.0);
	vec3 p = vec3(fract(UV), 0.0);
	d = mix(d, vec3(1e-4), lessThan(abs(d), vec3(1e-4)));
	vec3 tt = (step(vec3(0.0), d) - p) / d;
	float tm = min(tt.x, min(tt.y, tt.z));
	vec3 q = p + d * tm;
	float r = h1(id), r2 = h1(id + 17.3), r3 = h1(id + 41.7);
	vec3 wall = mix(vec3(0.72, 0.66, 0.58), vec3(0.50, 0.60, 0.64), r2) * mix(0.75, 1.0, r3);
	if (shop > 0.5) wall = mix(vec3(0.86, 0.84, 0.80), vec3(0.62, 0.50, 0.42), r2);
	vec3 c = wall;
	if (tm == tt.y) c = d.y > 0.0 ? vec3(0.85) : vec3(0.34, 0.24, 0.16);
	if (tm == tt.z) {                                                  // back wall: door or shelves
		vec2 k = q.xy;
		if (shop > 0.5) { vec2 g = fract(k * vec2(19.0, 7.0)); float it = h1(floor(k * vec2(19.0, 7.0)) + id * 3.1); c = mix(wall * 0.55, mix(vec3(0.62, 0.52, 0.42), vec3(it, h1(vec2(it, 2.0)), h1(vec2(it, 5.0))), 0.38) * (0.45 + 0.6 * it), step(0.14, g.x) * step(g.y, 0.35 + 0.5 * it) * step(k.y, 0.72)); }
		else { c *= 1.0 - 0.6 * step(abs(k.x - 0.25 - r * 0.5), 0.14) * step(k.y, 0.68); c = mix(c, vec3(r2, r3, r) * 0.6, step(abs(k.x - 0.78 + r * 0.5), 0.11) * step(abs(k.y - 0.58), 0.12)); }
	}
	// furniture plane halfway into the room
	float tf = 0.55 / max(d.z, 1e-4);
	vec3 f = p + d * tf;
	if (tf < tm && f.y < 0.30 + 0.12 * r && abs(f.x - 0.5) < 0.28 + 0.1 * r3) { c = shop > 0.5 ? mix(vec3(0.30, 0.20, 0.13), vec3(0.62, 0.60, 0.56), r3) : mix(vec3(0.16, 0.12, 0.10), vec3(r3 * 0.4, r * 0.3, r2 * 0.4), 0.5); q.z = 0.5; }
	c *= mix(1.0, 0.42, q.z);
	float curtain = (shop > 0.5) ? 0.0 : step(0.55, r3) * step(abs(p.x - 0.5) * -1.0 + 0.5, 0.10 + 0.30 * r2);
	vec3 cur = mix(vec3(0.78, 0.74, 0.68), vec3(0.45, 0.50, 0.55), r) * (0.75 + 0.25 * sin(p.x * 90.0));
	c = mix(c, cur, curtain);
	// after dark every window is lit: some rooms brightly, the others by a lamp or a screen in the corner
	float on = shop > 0.5 ? mix(0.55, 1.0, step(0.12, r)) : mix(0.34 + 0.3 * r2, 1.0, step(0.52, r));
	float day_on = shop > 0.5 ? step(0.12, r) : step(0.52, r);
	vec3 lamp = mix(vec3(1.0, 0.70, 0.40), vec3(0.80, 0.90, 1.0), step(0.78, r2));
	float fr = pow(1.0 - max(dot(-v, n), 0.0), 4.0);
	ALBEDO = c * 0.16 * (1.0 - fr);
	EMISSION = c * lamp * (mix(day_on * (shop * 0.45 + 0.03), on * 1.15, night) + 0.05 * (1.0 - night)) * (1.0 - fr * 0.7);
	ROUGHNESS = glass_rough;
	METALLIC = 0.0;
	SPECULAR = 0.9;
}

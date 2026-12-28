shader_type spatial;
// City streets. Lane paint, crossings and stop lines are derived from the world-space street grid.
global uniform float wetness;
global uniform float rain;
uniform sampler2D diff : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nor : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D mirror : source_color, repeat_disable, filter_linear, hint_default_black;   // the view from below the street, see looks.gd
uniform float mirror_on = 0.0;
uniform bool ribbon = false;    // free-standing road: UV holds (metres along, metres across)
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, 0.0, -1.0); }
float band(float x, float a, float b, float w) { return smoothstep(a - w, a + w, x) * (1.0 - smoothstep(b - w, b + w, x)); }
// c: across the road, l: signed distance along it from the junction centre
vec2 paint(float c, float l, float w) {
	float al = abs(l);
	float open = smoothstep(12.8, 12.9, al);
	float y = (band(abs(c), 0.07, 0.19, w)) * open;
	float white = band(abs(c), 4.10, 4.22, w) * open * step(0.35, fract(l / 6.0));
	white = max(white, band(al, 12.1, 12.55, w) * step(0.0, c * l) * step(abs(c), 6.6));
	white = max(white, band(al, 8.3, 11.3, w) * step(0.5, fract(c / 1.1 + 0.25)) * step(abs(c), 6.4));
	return vec2(y, white);
}
void fragment() {
	vec2 p = wp.xz;
	vec3 a = texture(diff, p * 0.22).rgb;
	vec3 r = texture(arm, p * 0.22).rgb;
	float big = texture(noise_tex, p * 0.013).r;
	float mid = texture(noise_tex, p * 0.09).r;
	float ax = mod(p.x + 60.0, 100.0) - 50.0;
	float az = mod(p.y + 50.0, 100.0) - 50.0;
	float w = max(fwidth(p.x), fwidth(p.y)) * 0.6 + 0.004;
	vec2 m = vec2(0.0);
	if (abs(ax) < 7.0) m = paint(ax, az, w);
	if (abs(az) < 7.0) m = max(m, paint(-az, ax, w));
	if (abs(az) < 7.0 && abs(ax) < 7.0) m = vec2(0.0);
	if (ribbon) { ax = UV.y; az = 100.0; float c = abs(UV.y); m = vec2(band(c, 0.07, 0.19, w), band(c, 5.9, 6.05, w)); }
	float worn = smoothstep(0.30, 0.52, texture(noise_tex, p * 0.35).r * 0.6 + mid * 0.5);
	a *= mix(0.74, 1.12, big) * vec3(0.94, 0.96, 1.0);
	// tyre-polished tracks and oil in lane centres
	float lane = abs(ax) < 7.0 ? ax : az;
	float oil = exp(-pow((abs(lane) - 2.2) * 1.5, 2.0)) * 0.18 * mid;
	a *= 1.0 - oil;
	a = mix(a, vec3(0.62, 0.42, 0.06) * (0.6 + mid * 0.6), m.x * worn * 0.92);
	a = mix(a, vec3(0.66, 0.66, 0.63) * (0.65 + mid * 0.5), m.y * worn * 0.92);
	float puddle = smoothstep(0.50, 0.60, mid * 0.55 + big * 0.5 + smoothstep(5.2, 7.0, abs(lane)) * 0.10) * smoothstep(0.35, 1.0, wetness);
	NORMAL_MAP = mix(texture(nor, p * 0.22).rgb, vec3(0.5, 0.5, 1.0), max(puddle, wetness * 0.45));
	if (rain > 0.02 && puddle > 0.1) {
		vec2 g = fract(p * 3.0) - 0.5; float id = fract(sin(dot(floor(p * 3.0), vec2(12.9, 78.2))) * 43758.5);
		float ph = fract(TIME * 1.4 + id); float ring = sin((length(g) - ph * 0.5) * 60.0) * exp(-pow((length(g) - ph * 0.5) * 16.0, 2.0)) * (1.0 - ph);
		NORMAL_MAP.xy += normalize(g + 1e-4) * ring * 0.22 * rain;
	}
	ALBEDO = a * mix(1.0, 0.52, wetness) * mix(1.0, 0.75, puddle);
	ROUGHNESS = mix(mix(clamp(r.g * 1.02, 0.55, 1.0), 0.30, wetness * 0.85), 0.035, puddle);
	SPECULAR = 0.5;
	if (mirror_on > 0.0 && !ribbon) {
		vec2 shake = (NORMAL_MAP.xy - 0.5) * vec2(0.035, 0.05) + (texture(noise_tex, p * 0.6).rg - 0.5) * 0.012;
		vec2 uv = vec2(1.0 - SCREEN_UV.x, SCREEN_UV.y) + shake;
		float still = max(puddle, smoothstep(0.52, 0.62, mid * 0.55 + big * 0.5) * 0.7);      // standing water is a clean mirror
		vec3 c = vec3(0.0);
		for (int q = -2; q <= 2; q++) c += texture(mirror, clamp(uv + vec2(0.0, float(q) * 0.011 * (1.0 - still)), 0.002, 0.998)).rgb * 0.2;
		float graze = pow(1.0 - clamp(dot(normalize(VIEW), normalize(NORMAL)), 0.0, 1.0), 3.0);
		float k = mirror_on * mix(0.10, 0.95, graze) * mix(0.55, 1.0, still);
		EMISSION = min(c, vec3(24.0)) * k;
		SPECULAR = 0.5 * (1.0 - 0.8 * mirror_on);        // the sky is already in the mirror
		ALBEDO *= 1.0 - 0.35 * mirror_on;
		ROUGHNESS = mix(ROUGHNESS, 0.28, mirror_on * 0.7);
	}
	AO = r.r;
}

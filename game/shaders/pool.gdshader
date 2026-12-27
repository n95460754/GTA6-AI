shader_type spatial;
global uniform float night;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, 0.0, -1.0); }
void fragment() {
	vec2 p = wp.xz; float t = TIME * 0.06;
	float a = texture(noise_tex, p * 0.16 + t).r, b = texture(noise_tex, p * 0.21 - t).r;
	vec2 g = vec2(a - texture(noise_tex, p * 0.16 + t + vec2(0.02, 0.0)).r, b - texture(noise_tex, p * 0.21 - t + vec2(0.0, 0.02)).r);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(g.x * 1.6, 1.0, g.y * 1.6)), 0.0)).xyz);
	float c = pow(1.0 - abs(a - b) * 2.4, 9.0);
	float tile = step(0.94, max(fract(p.x * 2.0), fract(p.y * 2.0)));
	vec3 col = mix(vec3(0.05, 0.42, 0.52), vec3(0.03, 0.30, 0.42), tile) + c * 0.16;
	ALBEDO = col * 0.8; EMISSION = col * night * 0.9; ROUGHNESS = 0.05; SPECULAR = 0.6;
}

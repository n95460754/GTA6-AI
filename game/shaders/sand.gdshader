shader_type spatial;
global uniform float wetness;
uniform sampler2D diff : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nor : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float sea = -1.0;
uniform float t_ = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, 0.0, -1.0); }
void fragment() {
	vec2 p = wp.xz;
	float big = texture(noise_tex, p * 0.011).r;
	vec3 a = mix(texture(diff, p * 0.35).rgb, texture(diff, p.yx * 0.083 + 0.3).rgb, 0.4);
	a = mix(a, vec3(dot(a, vec3(0.33))), 0.25) * vec3(1.20, 1.10, 0.94) * mix(0.86, 1.14, big);
	float wash = 0.5 + 0.5 * sin(t_ * 0.95 + p.y * 0.035 + texture(noise_tex, p * 0.01).r * 9.0);
	float hgt = wp.y - sea;
	float wet = clamp((1.0 - smoothstep(0.10, 0.62, hgt - wash * 0.10 - big * 0.18)) + wetness * 0.7, 0.0, 1.0);
	float film = (1.0 - smoothstep(0.03, 0.20, hgt - wash * 0.12));
	ALBEDO = a * mix(1.0, 0.47, wet);
	NORMAL_MAP = texture(nor, p * 0.35).rgb;
	NORMAL_MAP_DEPTH = mix(1.1, 0.15, max(film, wet * 0.5));
	ROUGHNESS = mix(mix(0.95, 0.38, wet), 0.06, film);
	AO = texture(arm, p * 0.35).r;
}

shader_type spatial;
// Tower facades: PBR texture set plus windows that switch on at night, different on every building.
global uniform float wetness;
global uniform float night;
uniform sampler2D diff : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nor : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D emi : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float tile = 0.03;
void fragment() {
	vec2 u = vec2(UV.x, -UV.y) * tile + COLOR.a * vec2(0.0, 0.0);
	vec3 o = texture(orm, u).rgb;
	ALBEDO = texture(diff, u).rgb * COLOR.rgb;
	NORMAL_MAP = texture(nor, u).rgb;
	ROUGHNESS = clamp(mix(o.g, o.g * 0.7, wetness), 0.06, 1.0);
	METALLIC = o.b;
	SPECULAR = 0.6;
	vec2 big = floor(u * 5.0 + COLOR.a * 31.0);
	float pick = fract(sin(dot(big, vec2(41.3, 289.1)) + COLOR.a * 77.0) * 4375.5);
	EMISSION = texture(emi, u).rgb * night * mix(0.45, 1.0, smoothstep(0.25, 0.5, pick)) * 1.5;
}

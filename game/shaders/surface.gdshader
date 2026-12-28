shader_type spatial;
// Generic tiled PBR surface with vertex tint, large-scale variation, ground grime and rain response.
global uniform float wetness;
uniform sampler2D diff : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nor : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float tile = 0.4;
uniform float grime = 0.0;
uniform float flatten = 0.0;   // 1 = keep only the texture's relief and take colour from the tint
uniform float metal = 0.0;
varying vec3 wp;
uniform float lift = 1.0;
uniform float dry = 0.0;       // 1 = under a roof, rain changes nothing
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 u = vec2(UV.x, -UV.y) * tile;
	vec3 a = texture(diff, u).rgb;
	vec3 r = texture(arm, u).rgb;
	vec2 vp = vec2(wp.x + wp.z, wp.y);
	float n = texture(noise_tex, mix(wp.xz, vp, step(abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y), 0.5)) * 0.045).r;
	float lum = dot(a, vec3(0.3, 0.59, 0.11));
	a = mix(a, vec3(clamp(lum * 1.6, 0.0, 1.1)), flatten) * COLOR.rgb;
	a *= mix(1.0, 0.80 + 0.36 * n, 0.8);
	float drip = texture(noise_tex, vec2((wp.x + wp.z) * 0.21, wp.y * 0.018)).r;
	a *= 1.0 - grime * ((1.0 - smoothstep(0.0, 1.3, wp.y - 0.15)) * 0.34 * n + smoothstep(0.52, 0.80, drip) * 0.22);
	float wet = wetness * (1.0 - dry);
	ALBEDO = a * lift * mix(1.0, 0.66, wet);
	NORMAL_MAP = texture(nor, u).rgb;
	ROUGHNESS = mix(r.g, r.g * 0.42, wet);
	METALLIC = metal;
	AO = r.r;
}

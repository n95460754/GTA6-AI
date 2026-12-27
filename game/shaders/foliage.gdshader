shader_type spatial;
render_mode cull_disabled, diffuse_burley;
global uniform float wind;
global uniform float wetness;
uniform vec3 tint : source_color = vec3(0.10, 0.19, 0.035);
uniform float sway = 1.0;
uniform bool textured = false;
uniform sampler2D diff : source_color, filter_linear_mipmap_anisotropic;
varying float rnd;
void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	rnd = fract(sin(dot(o.xz, vec2(12.9898, 78.233))) * 43758.5);
	float r = length(VERTEX.xz);
	float ph = TIME * (1.1 + wind * 1.6) + rnd * 6.28 + VERTEX.x * 0.35 + VERTEX.z * 0.28;
	float a = wind * sway * r * 0.055;
	VERTEX.y += sin(ph) * a * 0.8 - wind * wind * r * 0.05 * sway;
	VERTEX.x += (sin(ph * 0.8 + 1.0) * a - wind * wind * r * 0.07 * sway);
	VERTEX.z += cos(ph * 1.3) * a * 0.5;
}
void fragment() {
	vec4 c = textured ? texture(diff, UV) : vec4(tint * (0.72 + 0.5 * rnd) * mix(1.0, 1.5, UV.y), 1.0);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	ALBEDO = c.rgb;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ROUGHNESS = mix(0.52, 0.28, wetness);
	SPECULAR = 0.35;
	BACKLIGHT = c.rgb * vec3(1.1, 1.25, 0.5);
}

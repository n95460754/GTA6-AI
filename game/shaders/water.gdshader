shader_type spatial;
render_mode depth_draw_always, cull_disabled, diffuse_burley;
// Ocean: Gerstner swell, refraction, depth absorption, crest and shoreline foam.
global uniform float wind;
global uniform float night;
global uniform float rain;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float shore_x = 62.0;
uniform float sea = -1.0;
uniform float t_ = 0.0;
varying vec3 wp;
varying float crest;
varying float dist_;
vec3 gerst(vec2 p, vec2 d, float len, float amp, inout vec3 n) {
	float k = TAU / len; float w = sqrt(9.8 * k); float f = k * dot(d, p) - w * t_;
	float s = sin(f), c = cos(f);
	n -= vec3(d.x * k * amp * c, 0.0, d.y * k * amp * c);
	return vec3(-d.x * amp * 0.75 * c * -1.0, amp * s, -d.y * amp * 0.75 * c * -1.0);
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	dist_ = length(wp - CAMERA_POSITION_WORLD);
	float a = (0.16 + 0.55 * wind) * mix(0.10, 1.0, smoothstep(shore_x, shore_x + 75.0, wp.x)) * (1.0 - smoothstep(180.0, 900.0, dist_));
	vec3 n = vec3(0.0, 1.0, 0.0); vec3 o = vec3(0.0);
	o += gerst(wp.xz, normalize(vec2(-1.0, 0.18)), 26.0, 0.42 * a, n);
	o += gerst(wp.xz, normalize(vec2(-0.9, -0.42)), 14.5, 0.23 * a, n);
	o += gerst(wp.xz, normalize(vec2(-0.7, 0.75)), 7.9, 0.12 * a, n);
	o += gerst(wp.xz, normalize(vec2(-1.0, 0.02)), 4.6, 0.06 * a, n);
	VERTEX += o; wp += o; crest = o.y / max(a, 0.01);
	NORMAL = normalize(n);
}
void fragment() {
	vec2 p = wp.xz;
	float far = smoothstep(40.0, 500.0, dist_);
	vec2 e = vec2(0.02, 0.0);
	vec2 s1 = p * 0.055 + vec2(t_ * 0.018, t_ * 0.007), s2 = p * 0.17 + vec2(-t_ * 0.03, t_ * 0.022), s3 = p * 0.016 - vec2(t_ * 0.004);
	float h0 = texture(noise_tex, s1).r + texture(noise_tex, s2).r * 0.42 + texture(noise_tex, s3).r * 0.8;
	float hx = texture(noise_tex, s1 + e.xy).r + texture(noise_tex, s2 + e.xy).r * 0.42 + texture(noise_tex, s3 + e.xy).r * 0.8;
	float hz = texture(noise_tex, s1 + e.yx).r + texture(noise_tex, s2 + e.yx).r * 0.42 + texture(noise_tex, s3 + e.yx).r * 0.8;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz + vec3(h0 - hx, 0.0, h0 - hz) * mix(0.95, 0.42, far) * (0.7 + wind * 0.6 + rain * 0.4));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec2 suv = SCREEN_UV + wn.xz * 0.045 * (1.0 - far);
	float dz = texture(depth_tex, suv).r;
	vec4 up = INV_PROJECTION_MATRIX * vec4(suv * 2.0 - 1.0, dz, 1.0);
	float thick = max(0.0, -(up.z / up.w) + VERTEX.z);
	float dz0 = texture(depth_tex, SCREEN_UV).r;
	vec4 up0 = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, dz0, 1.0);
	float thick0 = max(0.0, -(up0.z / up0.w) + VERTEX.z);
	if (thick <= 0.0) { thick = thick0; suv = SCREEN_UV; }
	vec3 behind = textureLod(screen_tex, suv, min(3.0, thick * 0.25)).rgb;
	vec3 absorb = exp(-thick * vec3(0.42, 0.105, 0.075) * 1.1);
	vec3 deep = mix(vec3(0.004, 0.085, 0.12), vec3(0.004, 0.032, 0.062), smoothstep(110.0, 420.0, p.x));
	float light = mix(1.0, 0.035, night);
	float depth_v = (sea + 1.0) - (wp.y - thick * 0.35);
	float fn = texture(noise_tex, p * 0.20 + vec2(t_ * 0.02, 0.0)).r * 0.6 + texture(noise_tex, p * 0.72 - vec2(t_ * 0.03)).r * 0.4;
	float wash = 0.5 + 0.5 * sin(t_ * 0.95 + p.y * 0.035 + texture(noise_tex, p * 0.01).r * 9.0);
	float shore = (1.0 - smoothstep(0.0, 1.5 + wash * 1.3, thick0)) * smoothstep(0.30, 0.56, fn + 0.16 * wash);
	float surf = (1.0 - smoothstep(shore_x + 2.0, shore_x + 34.0, p.x)) * smoothstep(0.62, 0.95, sin(p.x * 0.42 + t_ * 0.95 + texture(noise_tex, p * vec2(0.004, 0.012)).r * 11.0)) * smoothstep(0.34, 0.60, fn);
	surf *= 1.0 - smoothstep(405.0, 412.0, p.y) * (1.0 - smoothstep(608.0, 620.0, p.y));   // no surf inside the harbour
	float caps = smoothstep(0.62, 1.0, crest * (0.55 + wind * 0.75)) * smoothstep(0.50, 0.68, fn) * (1.0 - far);
	float foam = clamp(shore * 0.9 + surf * 0.75 + caps * 0.7, 0.0, 1.0) * smoothstep(0.0, 0.06, thick0 + 0.03);
	ALBEDO = mix(deep * (1.0 - absorb) * 0.55, vec3(0.80, 0.84, 0.86), foam);
	EMISSION = behind * absorb * (1.0 - foam) * 0.92 + deep * (1.0 - absorb) * 0.55 * light * (1.0 - foam);
	EMISSION += vec3(0.02, 0.16, 0.15) * smoothstep(0.2, 1.1, crest) * 0.10 * light * (1.0 - far);
	ROUGHNESS = mix(mix(0.045, 0.16, far), 0.75, foam) + rain * 0.05;
	SPECULAR = 0.5;
	METALLIC = 0.0;
}

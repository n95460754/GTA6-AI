shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Light made visible by haze: brightest at the lamp and in the middle of the cone, gone at its end.
global uniform float night;
uniform vec3 tint : source_color = vec3(1.0, 0.78, 0.5);
uniform float power = 0.2;
uniform float haze = 0.0;         // more in fog and rain
uniform float fall = 1.6;
uniform bool by_day = false;      // the lamp decides itself when it is on
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 2.2);
	float along = pow(clamp(1.0 - UV.y * 2.0, 0.0, 1.0), fall);
	float dust = 0.75 + 0.5 * texture(noise_tex, wp.xz * 0.05 + vec2(TIME * 0.006, wp.y * 0.07)).r;
	float near = smoothstep(0.5, 3.0, -VERTEX.z);
	ALBEDO = tint * power * (1.0 + haze * 5.0) * edge * along * dust * near * (by_day ? 1.0 : night) * (1.0 - smoothstep(110.0, 190.0, -VERTEX.z));
}

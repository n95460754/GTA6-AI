shader_type spatial;
// Car paint with clear coat. wear brings scratches down to the primer first, then rust that creeps up from the sills.
global uniform float wetness;
uniform vec3 paint : source_color = vec3(0.8);
uniform float wear : hint_range(0.0, 1.0) = 0.0;
uniform float scuff : hint_range(0.0, 1.0) = 0.0;     // fresh damage: scratches without rust
uniform vec2 seed = vec2(0.0);
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying vec3 lp;
varying vec3 ln;
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	vec3 a = paint;
	float metal = 0.55, rough = 0.30, coat = 1.0;
	float marks = max(wear, scuff);
	if (marks > 0.01) {
		vec3 n = abs(ln);
		vec2 u = (n.y > n.x && n.y > n.z ? lp.xz : (n.x > n.z ? lp.zy : lp.xy)) + seed;
		float big = texture(noise_tex, u * 0.23).r;
		float fine = texture(noise_tex, u * 1.9 + 0.37).r;
		float grain = texture(noise_tex, u * 7.3).r;
		// dust and dull lacquer
		coat = 1.0 - 0.75 * wear;
		rough = mix(0.30, 0.52, wear * (0.5 + 0.5 * big));
		a *= 1.0 - 0.28 * wear * smoothstep(0.35, 0.75, fine) - 0.25 * wear * (1.0 - smoothstep(0.15, 0.7, lp.y));
		// scratches: noise pulled into long thin lines, only in patches
		vec2 g = vec2(u.x * 1.3 + u.y * 0.5, u.y * 21.0 - u.x * 3.0);
		float id = fract(sin(floor(g.y) * 91.7 + floor(g.x + fract(floor(g.y) * 0.37)) * 17.3) * 4375.5);
		float line = abs(fract(g.y) - 0.5 + (texture(noise_tex, u * 0.9).r - 0.5) * 0.5);
		float w = fwidth(g.y) + 0.01;
		float patch_ = smoothstep(0.70 - marks * 0.42, 0.80 - marks * 0.36, texture(noise_tex, u * 0.41 + 0.7).r + 0.12 * marks);
		float cut = (1.0 - smoothstep(0.02, 0.02 + w, line)) * patch_ * step(0.90 - 0.22 * marks, id) * clamp(0.12 / w, 0.0, 1.0);
		a = mix(a, vec3(0.62, 0.61, 0.59), cut * 0.6);
		rough = mix(rough, 0.45, cut);
		coat *= 1.0 - cut;
		// rust
		float low = 1.0 - smoothstep(0.12, 0.85, lp.y);
		float r = big * 0.55 + fine * 0.30 + grain * 0.15 + low * 0.20;
		float edge = 0.98 - wear * 0.42;
		float bare = smoothstep(edge - 0.05, edge, r) * step(0.2, wear);
		float rust = smoothstep(edge, edge + 0.035, r) * step(0.2, wear);
		a = mix(a, vec3(0.34, 0.32, 0.30), bare * 0.8);
		a = mix(a, mix(vec3(0.085, 0.030, 0.014), vec3(0.33, 0.115, 0.030), smoothstep(0.35, 0.68, grain * 0.6 + fine * 0.4)), rust);
		metal = mix(metal, 0.0, rust);
		rough = mix(rough, 0.92, rust);
		coat *= 1.0 - max(bare, rust);
		vec3 bump = vec3(dFdx(grain), dFdy(grain), 0.0) * rust * 0.9;
		NORMAL = normalize(NORMAL - clamp(bump, -0.4, 0.4));
	}
	ALBEDO = a;
	METALLIC = metal;
	SPECULAR = 0.6;
	ROUGHNESS = mix(rough, rough * 0.6, wetness);
	CLEARCOAT = coat;
	CLEARCOAT_ROUGHNESS = 0.04;
}

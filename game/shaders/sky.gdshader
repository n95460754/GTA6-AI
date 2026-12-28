shader_type sky;
// Time-of-day sky: atmosphere gradient, sun and moon discs, stars and two lit cloud layers.
uniform vec3 sun_dir = vec3(0.3, 0.6, 0.2);
uniform vec3 moon_dir = vec3(-0.3, 0.6, -0.2);
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.35;
uniform float cloud_quality = 1.0;
uniform float flash = 0.0;
uniform vec4 haze = vec4(0.0);   // fog colour, amount: thick fog swallows horizon and stars
uniform vec2 cloud_shift = vec2(0.0);
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

float hash(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }

float cloud(vec2 p) {
	float n = texture(noise_tex, p * 0.045).r * 0.62 + texture(noise_tex, p * 0.13 + 0.37).r * 0.26 + texture(noise_tex, p * 0.41 + 0.71).r * 0.12;
	float edge = mix(0.72, 0.18, cloud_cover);
	return smoothstep(edge, edge + 0.26, n);
}

void sky() {
	vec3 d = EYEDIR;
	float h = clamp(d.y, 0.0, 1.0);
	float s = sun_dir.y;
	float day = smoothstep(-0.06, 0.28, s);
	float gold = smoothstep(-0.20, 0.02, s) * (1.0 - smoothstep(0.08, 0.42, s));
	float az = dot(normalize(d.xz + 1e-5), normalize(sun_dir.xz + 1e-5)) * 0.5 + 0.5;
	az = clamp(az, 0.0, 1.0);
	float mu = clamp(dot(d, sun_dir), 0.0, 1.0);

	vec3 zen = mix(vec3(0.0035, 0.006, 0.016), vec3(0.085, 0.215, 0.52), day);
	zen = mix(zen, vec3(0.10, 0.13, 0.30), gold * 0.75);
	vec3 hor = mix(vec3(0.016, 0.020, 0.042), vec3(0.50, 0.66, 0.82), day);
	vec3 warm = mix(vec3(0.46, 0.27, 0.36), vec3(1.25, 0.50, 0.17), pow(az, 1.6));
	hor = mix(hor, warm, gold);
	float k = pow(1.0 - h, mix(4.5, 3.0, gold));
	vec3 col = mix(zen, hor, k);
	col += vec3(1.0, 0.36, 0.42) * gold * 0.16 * pow(1.0 - h, 1.6) * az;                    // pink band
	col += mix(vec3(1.0, 0.42, 0.14), vec3(1.0, 0.88, 0.70), day) * (pow(mu, 7.0) * 0.16 + pow(mu, 90.0) * 0.5) * smoothstep(-0.16, 0.05, s);
	col += vec3(0.10, 0.062, 0.035) * pow(1.0 - h, 9.0) * (1.0 - day) * (0.35 + 0.65 * (1.0 - smoothstep(-0.9, 0.3, d.x))); // city glow inland

	float over = smoothstep(0.55, 1.0, cloud_cover);
	vec3 grey = mix(vec3(0.010, 0.011, 0.016), vec3(0.34, 0.37, 0.41), day) + vec3(0.12, 0.07, 0.05) * gold;
	col = mix(col, grey * (0.75 + 0.35 * k), over * 0.88);

	if (!AT_CUBEMAP_PASS) {
		vec3 q = floor(d * 260.0);
		float st = step(0.9975, hash(q)) * (1.0 - smoothstep(0.0, 0.55, length(fract(d * 260.0) - 0.5)));
		col += st * (0.4 + hash(q + 3.0)) * (1.0 - day) * (1.0 - gold) * smoothstep(0.02, 0.25, d.y) * (1.0 - over);
		float md = dot(d, moon_dir);
		float disc = smoothstep(0.99985, 0.99990, md);
		col += (disc * vec3(0.95, 0.96, 1.0) * (0.75 + 0.35 * texture(noise_tex, d.xz * 14.0).r) * 1.6 + pow(max(md, 0.0), 900.0) * 0.10) * (1.0 - day) * (1.0 - over);
		float sd = smoothstep(0.99988, 0.99994, dot(d, sun_dir));
		col += sd * mix(vec3(9.0, 3.2, 1.1), vec3(16.0, 14.0, 11.0), day) * smoothstep(-0.03, 0.0, d.y) * (1.0 - over);
	}
	if (d.y > 0.005 && cloud_quality > 0.0) {
		vec2 p = d.xz / (d.y + 0.11) * 1.7 + cloud_shift;
		float c = cloud(p);
		vec2 ld = normalize(sun_dir.xz + 1e-5) * 0.55;
		float lit = 1.0 - 0.62 * cloud(p + ld * 0.6);
		if (cloud_quality > 1.0) lit = mix(lit, 1.0 - 0.7 * cloud(p + ld * 1.5), 0.4);
		vec3 sunc = mix(vec3(0.022, 0.026, 0.040), vec3(1.05, 1.02, 0.98), day);
		sunc = mix(sunc, mix(vec3(0.85, 0.42, 0.48), vec3(1.75, 0.72, 0.30), az), gold);
		vec3 shade = mix(vec3(0.007, 0.009, 0.016), vec3(0.36, 0.42, 0.52), day);
		shade = mix(shade, vec3(0.27, 0.19, 0.28), gold);
		vec3 cc = mix(shade, sunc, lit * lit);
		cc += sunc * pow(mu, 14.0) * (1.0 - c) * 0.9;
		cc = mix(cc, grey * (0.55 + 0.7 * lit), over * 0.85);
		cc += vec3(0.75, 0.8, 1.0) * flash * (0.4 + c);
		col = mix(col, cc, c * smoothstep(0.005, 0.16, d.y) * 0.93);
	}
	col += vec3(0.25, 0.28, 0.38) * flash * 0.5;
	COLOR = d.y < 0.0 ? mix(hor, hor * 0.35, min(1.0, -d.y * 4.0)) * (1.0 - over * 0.4) : col;
	COLOR = mix(COLOR, haze.rgb, haze.a * (1.0 - smoothstep(0.05, 0.75, d.y) * 0.65));
	// One broken number here spoils the light of the whole city: fog and reflections read this picture.
	// Seen on Windows with Direct3D 12, where whole evenings went white or black.
	COLOR = clamp(COLOR, vec3(0.0), vec3(24.0));
}

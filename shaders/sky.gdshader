shader_type sky;

uniform vec3 zenith_color : source_color = vec3(0.10, 0.26, 0.58);
uniform vec3 horizon_color : source_color = vec3(0.62, 0.74, 0.86);
uniform vec3 ground_color : source_color = vec3(0.11, 0.12, 0.14);
uniform vec3 sun_color : source_color = vec3(1.0, 0.78, 0.50);
uniform vec3 moon_dir = vec3(0.3, 0.5, -0.8);
uniform float cloud_cover = 0.35;
uniform float star_amount = 1.0;
uniform float night = 0.0;
uniform float flash = 0.0;
uniform sampler2D cloud_noise : repeat_enable, filter_linear;

void sky() {
	vec3 d = normalize(EYEDIR);
	float up = clamp(d.y, -1.0, 1.0);
	float hz = pow(1.0 - clamp(up, 0.0, 1.0), 3.0);
	vec3 col = mix(zenith_color, horizon_color, hz);

	// sun disc and glow (LIGHT0 is the sun directional light)
	vec3 sdir = normalize(LIGHT0_DIRECTION);
	float sd = max(dot(d, sdir), 0.0);
	col += sun_color * pow(sd, 6.0) * 0.30;
	col += sun_color * pow(sd, 48.0) * 0.55;
	col += sun_color * pow(sd, 220.0) * 0.90;
	col += sun_color * smoothstep(0.9992, 0.9998, sd) * 6.0;
	// warm horizon band on the sun side, plus cool anti-solar haze
	col += sun_color * pow(sd, 2.0) * hz * 0.42 * smoothstep(-0.15, 0.1, up);
	float anti = max(dot(d, -sdir), 0.0);
	col += vec3(0.42, 0.32, 0.52) * pow(anti, 3.0) * hz * 0.30 * smoothstep(-0.12, 0.12, up) * (1.0 - night);

	// moon
	float md = max(dot(d, normalize(moon_dir)), 0.0);
	col += vec3(0.72, 0.80, 1.0) * (smoothstep(0.9988, 0.9995, md) * 3.2 + pow(md, 24.0) * 0.12 * night);

	// stars
	if (night > 0.02 && up > -0.02) {
		vec3 sp = floor(d * 240.0);
		float rnd = fract(sin(dot(sp, vec3(12.9898, 78.233, 45.164))) * 43758.5453);
		float tw = 0.65 + 0.35 * sin(TIME * 2.6 + rnd * 90.0);
		float star = smoothstep(0.9970, 0.9990, rnd) * tw;
		col += vec3(0.85, 0.92, 1.0) * star * night * star_amount * smoothstep(0.0, 0.22, up);
	}

	// clouds projected on a virtual dome
	float cl = 0.0;
	if (up > 0.005) {
		vec2 cuv = d.xz / (up + 0.16) * 0.30 + vec2(TIME * 0.0045, TIME * 0.0022);
		float c1 = texture(cloud_noise, cuv).r;
		float c2 = texture(cloud_noise, cuv * 2.4 + vec2(-TIME * 0.008, 0.0)).r;
		float dens = c1 * 0.65 + c2 * 0.35;
		float lo = 1.0 - cloud_cover - 0.12;
		cl = smoothstep(lo, lo + 0.34, dens);
		vec3 ccol = mix(horizon_color * 1.08, vec3(0.98, 0.98, 1.0), 0.45);
		ccol += sun_color * pow(sd, 3.0) * 0.55;
		ccol *= (1.0 - night * 0.86);
		ccol += vec3(0.030, 0.036, 0.055) * night;
		// darken cloud bellies when overcast
		ccol *= mix(1.0, 0.62, smoothstep(0.55, 0.95, cl) * clamp(cloud_cover, 0.0, 1.0));
		col = mix(col, ccol, cl * smoothstep(0.0, 0.16, up) * 0.94);
	}

	// lightning flash
	col += vec3(0.72, 0.80, 1.0) * flash * (0.22 + 0.55 * cl);

	// below the horizon
	col = mix(col, ground_color, smoothstep(0.0, -0.14, up));

	COLOR = col;
}

shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D grass_alb : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grass_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_alb : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D sand_alb : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D sand_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D snow_alb : source_color, filter_linear_mipmap, repeat_enable;
uniform float wetness = 0.0;
uniform float snow_amount = 1.0;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 uv = wpos.xz;
	vec3 gn = wnrm;
	float slope = 1.0 - gn.y;
	// low frequency masks
	float macro = texture(grass_alb, uv * 0.011).g;
	float macro2 = texture(rock_alb, uv * 0.019).r;

	float w_rock = smoothstep(0.16, 0.40, slope + (macro2 - 0.5) * 0.14);
	float w_snow = smoothstep(44.0, 55.0, wpos.y + (macro - 0.5) * 14.0) * snow_amount * (1.0 - smoothstep(0.40, 0.72, slope));
	float w_sand = 1.0 - smoothstep(6.5, 8.7, wpos.y + (macro - 0.5) * 2.2);
	float w_grass = clamp(1.0 - max(w_rock, max(w_snow, w_sand)), 0.0, 1.0);
	// dirt on steep-ish grass transitions
	float w_dirt = smoothstep(0.10, 0.20, slope) * (1.0 - smoothstep(0.20, 0.36, slope));
	float tot = w_grass + w_rock + w_snow + w_sand + w_dirt * 0.6 + 0.0001;

	// albedo samples (two scales)
	vec3 g1 = texture(grass_alb, uv * 0.33).rgb;
	vec3 g2 = texture(grass_alb, uv * 0.071).rgb;
	vec3 g_mix = mix(g1, g2, 0.45);
	// lush low, dry higher
	float dry = smoothstep(14.0, 40.0, wpos.y + (macro - 0.5) * 16.0);
	vec3 grass_col = mix(g_mix * vec3(0.82, 1.02, 0.74), g_mix * vec3(1.22, 1.08, 0.70), dry);
	grass_col *= 0.80 + 0.45 * macro;

	vec3 r1 = texture(rock_alb, uv * 0.19 + gn.xz * 0.11).rgb;
	vec3 r2 = texture(rock_alb, uv * 0.061).rgb;
	vec3 dirt = mix(r2 * vec3(0.62, 0.52, 0.40), g2 * 0.8, 0.35);
	vec3 rock_col = mix(r1, r2, 0.4) * (0.72 + 0.5 * macro2);
	vec3 sand_col = texture(sand_alb, uv * 0.31).rgb;
	vec3 snow_col = texture(snow_alb, uv * 0.17).rgb * vec3(0.94, 0.97, 1.04);

	vec3 alb = (grass_col * w_grass + rock_col * w_rock + sand_col * w_sand + snow_col * w_snow + dirt * w_dirt * 0.6) / tot;

	// detail normals (world-space perturbation)
	vec2 d1 = texture(grass_nrm, uv * 0.33).xy * 2.0 - 1.0;
	vec2 d2 = texture(grass_nrm, uv * 0.071).xy * 2.0 - 1.0;
	vec2 dr = texture(rock_nrm, uv * 0.13).xy * 2.0 - 1.0;
	vec2 ds = texture(sand_nrm, uv * 0.31).xy * 2.0 - 1.0;
	vec2 dn = (d1 * 0.55 + d2 * 0.45) * w_grass + dr * 1.6 * w_rock + ds * 0.5 * w_sand;
	dn /= tot;
	float strength = 0.55 + 0.35 * w_rock;
	vec3 T = normalize(cross(gn, vec3(0.0, 0.0, 1.0)) + vec3(0.0001, 0.0, 0.0));
	vec3 B = cross(gn, T);
	vec3 nw = normalize(gn * 1.0 + T * dn.x * strength + B * (-dn.y) * strength);
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);

	// rain wetness darkens and smooths the ground
	alb *= mix(1.0, 0.72, wetness * (1.0 - w_snow));
	float rough = g_mix.b * 0.0 + mix(0.93 * w_grass + 0.82 * w_rock + 0.86 * w_sand + 0.55 * w_snow + 0.9 * w_dirt * 0.6, 0.0, 0.0) / tot;
	rough = mix(rough, 0.32, wetness * (1.0 - w_snow));

	ALBEDO = alb;
	ROUGHNESS = clamp(rough, 0.25, 1.0);
	METALLIC = 0.0;
	SPECULAR = 0.35;
}

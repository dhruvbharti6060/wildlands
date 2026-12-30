shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D grass_alb : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grass_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_alb : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D sand_alb : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D sand_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D snow_alb : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_rough : filter_linear_mipmap, repeat_enable;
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

	// packed detail: r = roughness variation, g = cavity / AO, b = grain
	vec3 micro = texture(detail_rough, uv * 0.37).rgb;
	vec3 micro2 = texture(detail_rough, uv * 0.09).rgb;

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
	// cliff strata bands and cracked rock detail
	float strata = 0.5 + 0.5 * sin(wpos.y * 0.52 + r2.r * 5.0 + macro2 * 3.0);
	rock_col *= 0.84 + 0.26 * strata;
	rock_col *= 0.86 + 0.28 * micro.b;
	vec3 sand_col = texture(sand_alb, uv * 0.31).rgb * (0.92 + 0.16 * micro.b);
	vec3 snow_col = texture(snow_alb, uv * 0.17).rgb * vec3(0.94, 0.97, 1.04);

	vec3 alb = (grass_col * w_grass + rock_col * w_rock + sand_col * w_sand + snow_col * w_snow + dirt * w_dirt * 0.6) / tot;

	// cavity ambient occlusion from the packed detail map
	alb *= mix(0.80, 1.0, micro2.g) * mix(0.90, 1.0, micro.g);
	alb *= 0.90 + 0.20 * micro.b;

	// detail normals (world-space perturbation)
	vec2 d1n = texture(grass_nrm, uv * 0.33).xy * 2.0 - 1.0;
	vec2 d2n = texture(grass_nrm, uv * 0.071).xy * 2.0 - 1.0;
	vec2 dr = texture(rock_nrm, uv * 0.13).xy * 2.0 - 1.0;
	vec2 dr2 = texture(rock_nrm, uv * 0.47 + gn.xz * 0.2).xy * 2.0 - 1.0;
	vec2 ds = texture(sand_nrm, uv * 0.31).xy * 2.0 - 1.0;
	vec2 dm1 = texture(detail_nrm, uv * 2.1).xy * 2.0 - 1.0;
	vec2 dm2 = texture(detail_nrm, uv * 0.63).xy * 2.0 - 1.0;
	vec2 dn = (d1n * 0.55 + d2n * 0.45) * w_grass + (dr * 1.35 + dr2 * 0.55) * w_rock + ds * 0.5 * w_sand;
	dn += (dm1 * 0.30 + dm2 * 0.55) * (0.35 + 0.65 * max(w_rock, w_sand));
	dn /= tot;
	float strength = 0.62 + 0.45 * w_rock;
	vec3 T = normalize(cross(gn, vec3(0.0, 0.0, 1.0)) + vec3(0.0001, 0.0, 0.0));
	vec3 B = cross(gn, T);
	vec3 nw = normalize(gn * 1.0 + T * dn.x * strength + B * (-dn.y) * strength);
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);

	// rain wetness darkens and smooths the ground, and forms shallow puddles
	float low = clamp(w_grass + w_sand + w_dirt, 0.0, 1.0);
	float puddle = smoothstep(0.52, 0.78, micro2.b * 0.55 + (1.0 - macro) * 0.45) * wetness * low * (1.0 - w_snow);
	alb *= mix(1.0, 0.70, wetness * (1.0 - w_snow));
	alb *= mix(1.0, 0.55, puddle);
	float rough = (0.93 * w_grass + 0.80 * w_rock + 0.86 * w_sand + 0.42 * w_snow + 0.9 * w_dirt * 0.6) / tot;
	rough *= 0.82 + 0.36 * micro.r;
	rough = mix(rough, 0.36, wetness * low * (1.0 - w_snow));
	rough = mix(rough, 0.05, puddle);

	ALBEDO = alb;
	ROUGHNESS = clamp(rough, 0.04, 1.0);
	METALLIC = 0.0;
	SPECULAR = mix(0.35, 0.62, max(puddle, w_snow * 0.45));
}

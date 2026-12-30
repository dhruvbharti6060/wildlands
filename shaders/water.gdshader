shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D water_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D shore_mask : filter_linear, repeat_disable;
uniform vec3 deep_color : source_color = vec3(0.015, 0.075, 0.11);
uniform vec3 shallow_color : source_color = vec3(0.10, 0.34, 0.36);
uniform vec3 sky_tint : source_color = vec3(0.55, 0.68, 0.86);
uniform vec3 foam_color : source_color = vec3(0.92, 0.96, 1.0);
uniform float rain = 0.0;
uniform float world_half = 240.0;
uniform float sun_glint = 1.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wuv = (wpos.xz + world_half) / (world_half * 2.0);
	vec4 sh = texture(shore_mask, wuv);
	float shallow = clamp(sh.r, 0.0, 1.0);

	// three scrolling normal layers
	vec2 uv1 = wpos.xz * 0.060 + TIME * vec2(0.014, 0.020);
	vec2 uv2 = wpos.xz * 0.125 + TIME * vec2(-0.024, 0.013);
	vec2 n1 = texture(water_nrm, uv1).xy * 2.0 - 1.0;
	vec2 n2 = texture(water_nrm, uv2).xy * 2.0 - 1.0;
	vec2 uv3 = wpos.xz * 0.52 + TIME * vec2(0.05, -0.04);
	vec2 n3 = texture(water_nrm, uv3).xy * 2.0 - 1.0;
	vec2 dn = (n1 * 0.55 + n2 * 0.30 + n3 * 0.15);
	// rain rings
	if (rain > 0.01) {
		vec2 ruv = wpos.xz * 0.9;
		float r1 = texture(water_nrm, ruv + vec2(TIME * 0.05, 0.0)).x - 0.5;
		float r2 = texture(water_nrm, ruv * 1.7 - vec2(0.0, TIME * 0.06)).y - 0.5;
		dn += vec2(r1, r2) * 1.3 * rain;
	}
	vec3 nw = normalize(vec3(dn.x * 0.55, 1.0, dn.y * 0.55));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);

	// shore foam: static band + softly animated edge
	float wave = 0.55 + 0.45 * sin(TIME * 1.4 + wpos.x * 0.45 + wpos.z * 0.38);
	float foam = clamp(sh.g * wave * 1.25, 0.0, 1.0);
	foam = smoothstep(0.25, 0.85, foam);

	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 4.0);

	vec3 col = mix(deep_color, shallow_color, shallow);
	col = mix(col, sky_tint, fres * 0.78);
	col = mix(col, foam_color, foam);

	ALBEDO = col;
	EMISSION = col * (0.06 + 0.14 * fres) + foam_color * foam * 0.10;
	ROUGHNESS = mix(0.06, 0.32, foam);
	METALLIC = 0.0;
	SPECULAR = 0.65;
	ALPHA = clamp(mix(0.92, 0.50, shallow) + foam * 0.45 + fres * 0.3, 0.0, 0.98);
}

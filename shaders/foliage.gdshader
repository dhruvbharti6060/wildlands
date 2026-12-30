shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 tint_a : source_color = vec3(0.22, 0.42, 0.20);
uniform vec3 tint_b : source_color = vec3(0.42, 0.56, 0.22);
uniform vec3 snow_tint : source_color = vec3(0.85, 0.90, 0.96);
uniform float snow_line = 46.0;
uniform float wind_strength = 0.16;
uniform float translucency = 0.25;
uniform float roughness = 0.82;

varying float bend;
varying vec3 wpos;
varying vec3 inst_tint;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	bend = COLOR.r;
	inst_tint = INSTANCE_CUSTOM.rgb;
	float t = TIME * 1.7 + wpos.x * 0.11 + wpos.z * 0.13;
	float sway = (sin(t) + 0.45 * sin(t * 2.3 + 1.3)) * wind_strength;
	float gust = sin(TIME * 0.37 + wpos.x * 0.02) * 0.5 + 0.5;
	VERTEX.x += sway * bend * (0.6 + 0.8 * gust);
	VERTEX.z += cos(t * 0.8) * wind_strength * 0.6 * bend;
}

void fragment() {
	vec3 tex = texture(albedo_tex, UV).rgb;
	vec3 tint = mix(tint_a, tint_b, clamp(inst_tint.r, 0.0, 1.0)) * (0.72 + 0.55 * inst_tint.g);
	vec3 col = tex * 2.4 * tint * (0.72 + 0.42 * bend);
	// broad colour drift across the canopy so crowns do not look flat
	float drift = 0.88 + 0.24 * sin(wpos.x * 0.41 + wpos.z * 0.33 + wpos.y * 0.7);
	col *= drift;
	// snow dusting above the snow line
	float sn = smoothstep(snow_line - 4.0, snow_line + 6.0, wpos.y) * 0.85;
	// top faces catch more snow
	sn *= clamp(0.55 + 0.45 * (wpos.y - (wpos.y - 1.0)) + 0.0, 0.0, 1.0);
	col = mix(col, snow_tint, sn);
	ALBEDO = col;
	ROUGHNESS = roughness;
	METALLIC = 0.0;
	SPECULAR = 0.42;
	BACKLIGHT = col * translucency;
}

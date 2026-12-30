shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled, depth_draw_opaque;

uniform sampler2D blade_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float wind_strength = 0.22;
uniform float density_fade_start = 52.0;
uniform float density_fade_end = 78.0;
uniform float tint_mix = 1.0;

varying float hgt;
varying vec3 inst_var;
varying float dist_fade;

void vertex() {
	// VERTEX is in local space of the multimesh instance; UV.y = 0 at base, 1 at tip
	hgt = 1.0 - UV.y;
	inst_var = INSTANCE_CUSTOM.rgb;
	vec3 wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// world position of this instance's base (for coherent waves)
	vec3 origin = MODEL_MATRIX[3].xyz;
	float t = TIME * 1.9 + origin.x * 0.21 + origin.z * 0.17;
	float gust = sin(TIME * 0.4 + origin.x * 0.03) * 0.5 + 0.5;
	float sway = (sin(t) + 0.5 * sin(t * 2.1 + origin.z * 0.5)) * wind_strength * (0.5 + 0.8 * gust);
	vec3 wdir = normalize((MODEL_MATRIX * vec4(0.35, 0.0, 0.2, 0.0)).xyz + vec3(0.001));
	VERTEX += wdir * sway * hgt * hgt * 1.6;
	// distance fade to keep fill rate low far away
	vec3 cam = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float d = distance(cam, origin);
	float sc = 1.0 - smoothstep(density_fade_end - 12.0, density_fade_end, d);
	VERTEX *= sc;
	dist_fade = sc;
}

void fragment() {
	vec4 tex = texture(blade_tex, UV);
	if (tex.a < 0.32 || dist_fade < 0.05) {
		discard;
	}
	vec3 tint_col = mix(vec3(0.62, 0.86, 0.50), vec3(1.05, 0.96, 0.58), inst_var.r);
	vec3 tint = mix(vec3(1.0), tint_col, tint_mix) * (0.70 + 0.5 * inst_var.g);
	vec3 col = tex.rgb * tint * (0.70 + 0.5 * inst_var.g);
	// fake ambient occlusion at the base
	col *= mix(0.40, 1.12, hgt * hgt);
	ALBEDO = col;
	ROUGHNESS = 0.85;
	BACKLIGHT = col * 0.35;
	ALPHA = 1.0;
	// keep the fake lighting soft: bend normal upward
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.75));
}

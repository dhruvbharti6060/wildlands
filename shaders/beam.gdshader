shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 beam_color : source_color = vec3(1.0, 0.62, 0.22);
uniform float intensity = 1.0;
uniform float height = 90.0;
uniform float fade_power = 1.4;

varying float h01;

void vertex() {
	h01 = clamp(VERTEX.y / height + 0.5, 0.0, 1.0);
}

void fragment() {
	float edge = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	edge = pow(clamp(edge, 0.0, 1.0), 1.5);
	float a = (1.0 - h01) * (1.0 - h01) * 0.0 + (1.0 - h01) * 0.65 + 0.15;
	float flick = 0.86 + 0.14 * sin(TIME * 3.1 + h01 * 12.0);
	ALBEDO = beam_color * intensity * flick;
	ALPHA = clamp((0.35 + edge * 0.8) * a, 0.0, 1.0);
}

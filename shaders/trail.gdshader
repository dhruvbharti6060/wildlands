shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.72, 0.35);
uniform float opacity = 0.0;

void fragment() {
	ALBEDO = color;
	ALPHA = clamp(opacity * (0.35 + 0.65 * UV.y), 0.0, 1.0);
}

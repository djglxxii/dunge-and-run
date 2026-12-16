shader_type spatial;
// A glow drawn over a monster sprite: white-hot when a blow lands, a low pulse
// while it prepares an ability.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D sheet : source_color, filter_nearest;
uniform vec3 tint : source_color = vec3(1.0);
uniform float amount = 1.0;
void vertex() {
	// Match the sprite's Y-axis billboard.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(normalize(cross(vec3(0.0, 1.0, 0.0), MAIN_CAM_INV_VIEW_MATRIX[2].xyz)), 0.0),
		vec4(0.0, 1.0, 0.0, 0.0),
		vec4(normalize(cross(MAIN_CAM_INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0),
		MODEL_MATRIX[3]);
}
void fragment() {
	ALBEDO = tint * amount;
	ALPHA = texture(sheet, UV).a;
}

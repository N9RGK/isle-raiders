shader_type spatial;
render_mode unshaded, shadows_disabled, depth_test_disabled, cull_disabled;
uniform float fill = 1.0;
uniform vec3 tone : source_color = vec3(1.0);
uniform vec3 back : source_color = vec3(0.24, 0.19, 0.28);

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 edge = min(UV, 1.0 - UV) * vec2(7.0, 1.0);
	bool rim = min(edge.x, edge.y) < 0.2;
	ALBEDO = (!rim && UV.x < fill) ? tone : back;
	ALPHA = 0.95;
}

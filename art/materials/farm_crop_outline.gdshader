// Obwódka uprawy w nowym wyglądzie: jak Outline, ale idzie za zwisaniem i pazurami.
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque, shadows_disabled;
#include "res://art/materials/farm_crop_shape.gdshaderinc"
uniform vec4 color : source_color = vec4(1.0, 0.95, 0.55, 1.0);
uniform float width = 0.025;

void vertex() {
	crop_shape(VERTEX, NORMAL, UV2, TIME);
	VERTEX += normalize(NORMAL) * width;
}

void fragment() {
	ALBEDO = color.rgb;
}

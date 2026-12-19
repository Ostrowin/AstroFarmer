// Jasna krawędź postaci (material_overlay): odcina farmera i stworzenia od ciemnego planu. Mocniejsza od góry.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;

uniform vec3 color : source_color = vec3(1.0);
uniform float power = 3.0;

void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), power);
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	ALBEDO = color * f * (0.35 + 0.65 * clamp(dot(NORMAL, up) + 0.4, 0.0, 1.0));
}

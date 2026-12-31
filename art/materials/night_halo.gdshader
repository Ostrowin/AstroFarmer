// Miękka poświata na ziemi pod znajdźką albo krzewem, tylko nocą (MeadowLook, ciemna noc łąki). W dzień płytka znika.
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://art/materials/common.gdshaderinc"

instance uniform vec3 color : source_color = vec3(0.6, 0.8, 1.0);
uniform float strength = 0.3;

void vertex() {
	VERTEX *= step(0.01, night);
}

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float k = 1.0 - smoothstep(0.0, 1.0, d);
	ALBEDO = color * k * k * strength * night * (0.9 + 0.1 * sin(TIME * 1.1 + NODE_POSITION_WORLD.x));
}

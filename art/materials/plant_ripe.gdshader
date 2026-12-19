// Nakładka (material_overlay) na model dojrzałej rośliny: ciepła, pulsująca krawędź, widoczna z daleka i nocą.
// Pulsuje w rytmie złotego pierścienia w glebie (ta sama faza rośliny, plant_soil.gdshader).
// Gdy gracz celuje w roślinę, nakładkę na chwilę zastępuje obwódka (Outline), potem wraca.
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

#include "res://art/materials/common.gdshaderinc"

instance uniform float phase = 0.0;
uniform vec3 color : source_color = vec3(1.0, 0.78, 0.32);

void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	float pulse = 0.55 + 0.45 * sin(TIME * 2.2 + phase * 6.2832);
	ALBEDO = color * fres * pulse * mix(0.3, 0.55, night);
}

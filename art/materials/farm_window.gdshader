// Świecące szyby i lampy budynków farmy: ciepły środek, ciemniejszy brzeg, plamy farby. UV = miejsce na szybie (-1..1).
shader_type spatial;
render_mode unshaded;
#include "res://art/materials/common.gdshaderinc"
#include "res://art/materials/look.gdshaderinc"
uniform float lit;
uniform float night_power = 1.55;  // warsztat świeci słabiej niż dom
varying vec3 op;
void vertex() { op = VERTEX; }
void fragment() {
	// UV = miejsce na szybie (-1..1): jaśniej na dole przy lampie, ciemniej przy ramie, plamy farby.
	float r = length(UV);
	float t = texture(look_paint_tex, op.xy * 0.5 + op.z * 0.5).r;
	float lamp = 1.0 - smoothstep(0.0, 1.25, length(UV - vec2(0.1, -0.25)));
	vec3 c = mix(vec3(0.95, 0.30, 0.05), vec3(1.0, 0.72, 0.20), clamp(lamp * 1.1 + (t - 0.5) * 0.9, 0.0, 1.0));
	c *= mix(1.0, 0.6, smoothstep(0.75, 1.0, r));
	// Alfa 0 = lampka na antenie, powoli mruga.
	c *= mix(mix(0.55, 1.15, smoothstep(0.2, 0.8, sin(TIME * 2.0) * 0.5 + 0.5)), 1.0, COLOR.a);
	ALBEDO = COLOR.rgb * c * mix(0.95, night_power, lit) * (1.0 + 0.03 * sin(TIME * 2.3) * lit);
}

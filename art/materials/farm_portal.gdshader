// Portal bramy na farmie: malowany wir z trzech szerokich ramion, powoli się kręci. Świeci sam, nocą mocniej.
// UV = miejsce na tarczy (-1..1), lit: 0 dzień, 1 noc.
shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://art/materials/common.gdshaderinc"
#include "res://art/materials/look.gdshaderinc"
uniform float lit;
void fragment() {
	float r = length(UV);
	float turn = atan(UV.y, UV.x) + r * 3.4 - TIME * 0.35;
	// Plamy farby kręcą się razem z wirem.
	vec2 q = mat2(vec2(cos(TIME * 0.35), -sin(TIME * 0.35)), vec2(sin(TIME * 0.35), cos(TIME * 0.35))) * UV;
	float t = texture(look_paint_tex, q * 0.45).r - 0.5;
	float arm = smoothstep(-0.8, 0.8, sin(turn * 3.0) + t * 0.5);
	float calm = smoothstep(0.05, 0.4, r);
	vec3 c = mix(vec3(0.01, 0.42, 0.66), vec3(0.02, 0.68, 0.80), mix(1.0, arm, calm)) * (1.0 + t * 0.5);
	c = mix(c, vec3(0.62, 1.0, 0.92), (1.0 - smoothstep(0.0, 0.38, r + t * 0.12)) * 0.9);
	c = mix(c, vec3(0.30, 0.95, 0.95), smoothstep(0.86, 1.0, r + t * 0.06) * 0.8);
	ALBEDO = c * mix(1.1, 1.5, lit) * (1.0 + 0.04 * sin(TIME * 1.3));
}

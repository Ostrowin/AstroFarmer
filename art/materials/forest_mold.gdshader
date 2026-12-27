// Świecąca pleśń we wnękach jaskiń (tools/forest_models/caves.gd). COLOR.r = środek poduszki, COLOR.g = własny rytm.
// Świeci słabo i ma cieniowanie: mały akcent w kolorze nocy lasu, nie lampa.
shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;

#include "res://art/materials/common.gdshaderinc"
#include "res://art/materials/look.gdshaderinc"

uniform vec3 bright : source_color = vec3(0.17, 0.77, 0.8);
uniform vec3 deep : source_color = vec3(0.05, 0.22, 0.34);
uniform float glow = 1.3;

void fragment() {
	float k = smoothstep(0.25, 1.0, COLOR.r);
	vec3 col = mix(deep, bright, k);
	float breath = 0.5 + 0.5 * sin(TIME * 0.6 + COLOR.g * 6.2831);
	ALBEDO = col * 0.8;
	ROUGHNESS = 1.0;
	EMISSION = col * (0.1 + 0.9 * k * k) * glow * (0.7 + 0.5 * breath);
	LOOK_FRAGMENT(1.0, 0.3, 0.0, 0.3)
}

void light() {
	LOOK_LIGHT(0.3)
}

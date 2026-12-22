// Nowy wygląd (look.gdshaderinc) shadera marsh_mud.gdshader; podmienia go Stylize. Duże plamy błota i kręgi od środka
// (tam czeka Bogmaw) jako jaśniejsze pierścienie, bo w malowanym świetle nie ma połysku.
shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;

#include "res://art/materials/common.gdshaderinc"
#include "res://art/materials/look.gdshaderinc"

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 c_dark : source_color = vec3(0.035, 0.03, 0.018);
uniform vec3 c_light : source_color = vec3(0.09, 0.075, 0.04);
uniform vec2 center = vec2(0.0);

varying vec3 wp;

float n(vec2 p, float meters) {
	return texture(noise_tex, p / meters).r;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wp.xz;
	float d = length(p - center);
	float rings = pow(0.5 + 0.5 * sin(d * 2.2 - TIME * 1.1), 6.0) * (1.0 - smoothstep(2.0, 9.0, d));
	ALBEDO = mix(c_dark, c_light, clamp(smoothstep(0.35, 0.65, n(p, 7.0)) * 0.7 + rings * 0.6, 0.0, 1.0));
	ROUGHNESS = 0.9;
	LOOK_FRAGMENT_LITE(6.0, 0.9, 1.0, 0.0)
}

void light() {
	LOOK_LIGHT(0.0)
}

// Woda Parujących Źródeł: turkus z jaśniejszym brzegiem, drobne zmarszczki od bijącej wody, połysk;
// nocą lekko świeci (ciepło w zimnym świecie). Bez przezroczystości.
shader_type spatial;
render_mode specular_schlick_ggx;

uniform vec3 deep : source_color = vec3(0.05, 0.42, 0.5);
uniform vec3 shallow : source_color = vec3(0.35, 0.85, 0.82);
uniform vec3 glow_color : source_color = vec3(0.25, 0.9, 0.8);
#include "res://art/materials/common.gdshaderinc"
uniform vec2 center = vec2(0.0);
uniform float radius = 4.0;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float d = clamp(length(wp.xz - center) / radius, 0.0, 1.0);
	vec2 uv = wp.xz * 0.35;
	float a = texture(noise_tex, uv + vec2(TIME * 0.03, TIME * 0.02)).r;
	float b = texture(noise_tex, uv * 1.7 - vec2(TIME * 0.025, -TIME * 0.035)).r;
	float rings = sin(d * 18.0 - TIME * 1.6) * (1.0 - d) * 0.5;
	vec3 nrm = normalize(vec3((a - b) * 0.6 + rings * 0.15, 1.0, (b - a) * 0.6));
	NORMAL = normalize((VIEW_MATRIX * vec4(nrm, 0.0)).xyz);
	ALBEDO = mix(deep, shallow, smoothstep(0.55, 1.0, d) * 0.8 + a * 0.15);
	ROUGHNESS = 0.05;
	SPECULAR = 0.6;
	EMISSION = glow_color * (0.12 + night * 0.6) * (1.0 - d * 0.5);
}

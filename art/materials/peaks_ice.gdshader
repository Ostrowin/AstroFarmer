// Lód Mroźnych Szczytów (sople, seraki, szklane drzewa, bryła wokół robota). Bez przezroczystości (taniej
// i bez kłopotów z kolejnością rysowania): gładki połysk, chłodny odcień, który ciemnieje "w głąb" (patrząc
// prostopadle widać ciemniejszy środek, przy krawędziach jasny odblask jak od nieba), drobne pęknięcia
// i pęcherzyki z szumu, nocą lekko świeci błękitem (maska: alfa koloru wierzchołka). Śnieg na wierzchu
// z koloru wierzchołka (biały) albo z `snow_cover` wg normalnej w świecie.
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform vec3 albedo : source_color = vec3(0.62, 0.84, 0.97);
uniform vec3 deep_color : source_color = vec3(0.12, 0.36, 0.6);
uniform float roughness = 0.08;
uniform vec3 glow_color : source_color = vec3(0.35, 0.8, 1.0);
uniform float strength_day = 0.05;
uniform float strength_night = 0.4;
#include "res://art/materials/common.gdshaderinc"
uniform float snow_cover = 0.0;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

varying vec3 wp;
varying vec3 wnorm;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float tex = texture(noise_tex, wp.xz * 0.3 + wp.y * 0.11).r;
	float bubbles = smoothstep(0.7, 0.75, texture(noise_tex, wp.xy * 1.7 + wp.z * 0.4).r);
	vec3 col = mix(albedo, deep_color * albedo * 1.6, facing * 0.75);
	col = mix(col, vec3(0.95, 0.98, 1.0), bubbles * 0.35);
	col *= 0.9 + 0.2 * tex;
	vec3 vc = COLOR.rgb;
	float white = smoothstep(0.92, 1.0, min(vc.r, min(vc.g, vc.b)));
	col = mix(col * vc, vec3(0.94, 0.97, 1.0), white);
	if (snow_cover > 0.0) {
		col = mix(col, vec3(0.94, 0.97, 1.0), smoothstep(0.6, 0.85, wnorm.y) * snow_cover);
	}
	ALBEDO = col;
	ROUGHNESS = mix(roughness, 0.7, white);
	SPECULAR = 0.75;
	RIM = 0.6 * (1.0 - white);
	RIM_TINT = 0.2;
	EMISSION = glow_color * mix(strength_day, strength_night, night) * COLOR.a * (1.0 - white) * (0.6 + 0.4 * tex);
}

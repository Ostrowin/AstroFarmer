// Przezroczysty lód i błony etapu 3 Mroźnych Szczytów: okna czystego lodu w lodowcu (widać Hjaltara), kielichy
// Thawborera (widać sznur ciepła w środku), bańka latarni Mimika. Kolor z wierzchołków, przy krawędziach mniej
// przezroczysty i jaśniejszy (jak szkło), rysy i pęcherzyki z szumu.
shader_type spatial;
render_mode cull_back, depth_prepass_alpha, specular_schlick_ggx;

uniform vec3 albedo : source_color = vec3(0.7, 0.9, 1.0);
uniform float alpha = 0.35;
uniform float edge_alpha = 0.5;
uniform float roughness = 0.05;
uniform float scratches = 0.0;
// Biały wierzchołek to śnieg (płyta lodu); siatki bez koloru wierzchołków (woda, okna) mają biel zawsze, więc domyślnie nie.
uniform bool vertex_snow = false;
// Nawiany śnieg z szumu w świecie (płyta lodu): miękkie łaty, 0 = brak.
uniform float drift = 0.0;
uniform vec3 glow_color : source_color = vec3(0.5, 0.85, 1.0);
uniform float strength_day = 0.0;
uniform float strength_night = 0.15;
#include "res://art/materials/common.gdshaderinc"
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - facing, 2.0);
	float nz = texture(noise_tex, wp.xz * 0.45).r;
	float line = smoothstep(0.47, 0.495, nz) * (1.0 - smoothstep(0.505, 0.53, nz));
	float bubble = smoothstep(0.72, 0.76, texture(noise_tex, wp.xz * 2.3).r);
	float marks = clamp(line * 0.6 + bubble * 0.5, 0.0, 1.0) * scratches;
	vec3 col = albedo * mix(vec3(1.0), COLOR.rgb, 0.6);
	// Biały wierzchołek = łata śniegu na lodzie (nieprzezroczysta), jak w peaks_ice.
	float dn = texture(noise_tex, wp.xz * 0.035).r * 0.75 + texture(noise_tex, wp.xz * 0.21).r * 0.25;
	float drifts = drift * smoothstep(0.5, 0.62, dn);
	float snow = vertex_snow ? smoothstep(0.92, 1.0, min(COLOR.r, min(COLOR.g, COLOR.b))) : 0.0;
	snow = max(snow, drifts);
	ALBEDO = mix(mix(col, vec3(0.95, 0.98, 1.0), marks), vec3(0.72, 0.8, 0.92), snow);
	ALPHA = clamp(alpha + edge_alpha * rim + marks * 0.5 + snow, 0.0, 1.0);
	ROUGHNESS = mix(roughness, 0.7, snow);
	SPECULAR = 0.7;
	EMISSION = glow_color * mix(strength_day, strength_night, night);
}

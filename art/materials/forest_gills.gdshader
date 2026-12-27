// Blaszki olbrzymów w nowym wyglądzie: szerokie, równe pasy, jaśniejsze ku brzegowi (wzór: gill.gdshader z FO_M).
// UV.x = numer blaszki (całkowity na grzbiecie), UV.y = 0 przy trzonie, 1 na brzegu. Rowki są też w siatce,
// więc światło i cień rysują bryłę, a świecenie nie jest płaską plamą.
shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;

#include "res://art/materials/common.gdshaderinc"
#include "res://art/materials/look.gdshaderinc"

uniform vec3 bright : source_color = vec3(0.17, 0.77, 0.8);
uniform vec3 deep : source_color = vec3(0.04, 0.2, 0.32);
uniform float glow = 1.5;
uniform float wave = 0.025;
uniform float hang = 0.0;  // nici i krople pod kapeluszem: kołysanie w metrach, COLOR.a = 0 przy kapeluszu, 1 na końcu

varying float phase;

void vertex() {
	phase = hash(MODEL_MATRIX[3].xz) * 6.2831;
	float r = length(VERTEX.xz);
	VERTEX.y += sin(TIME * 0.7 + atan(VERTEX.z, VERTEX.x + 1e-5) * 3.0 + phase) * wave * r * r;
	if (hang > 0.0) {
		VERTEX.xz += vec2(sin(TIME * 0.9 + phase + VERTEX.x), cos(TIME * 0.7 + phase + VERTEX.z)) * hang * COLOR.a * wind_strength;
	}
}

void fragment() {
	float band = abs(fract(UV.x) - 0.5) * 2.0;           // 1 = grzbiet blaszki, 0 = rowek
	float far = smoothstep(0.3, 1.2, fwidth(UV.x));      // z daleka pasy zlewają się w równy kolor, bez mory
	band = mix(smoothstep(0.2, 0.8, band), 0.5, far);
	float out_k = smoothstep(0.05, 0.95, UV.y);
	vec3 col = mix(deep, bright, out_k * (0.3 + 0.7 * band));
	// Każdy grzyb oddycha światłem w swoim rytmie.
	float breath = 0.5 + 0.5 * sin(TIME * 0.45 + phase) * sin(TIME * 0.17 + phase * 3.0);
	ALBEDO = col * 0.7;
	AO = 0.4 + 0.6 * out_k;
	ROUGHNESS = 1.0;
	EMISSION = col * (0.2 + 0.8 * out_k) * glow * (0.75 + 0.5 * breath);
	// Nocą świeci słabo sam brzeg (wave_color.a = 1 to noc), resztę rozświetla fala od kroków.
	float dusk = clamp(wave_color.a * 1.6, 0.0, 1.0);
	EMISSION *= mix(1.0, 0.03 + 0.3 * smoothstep(0.8, 1.0, UV.y), dusk);
	ALBEDO *= mix(1.0, 0.5, dusk);
	LOOK_FRAGMENT(4.0, 0.25, 0.0, 0.0)
}

void light() {
	LOOK_LIGHT(0.4)
}

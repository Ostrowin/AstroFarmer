shader_type spatial;
// Skały z RockGen: kolor z wierzchołków, warstwy osadów (pasy wysokości z szumem),
// ziarno skały, mech na powierzchniach zwróconych w górę, nocą świecące drobinki w mchu.

uniform vec3 moss : source_color = vec3(0.16, 0.42, 0.36);
uniform vec3 moss_glow : source_color = vec3(0.3, 1.0, 0.8);
uniform float moss_amount = 0.55;
#include "res://art/materials/common.gdshaderinc"

varying vec3 lp;
varying vec3 wn;

void vertex() {
	lp = VERTEX;
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	float strata = sin(lp.y * 6.0 + noise3(lp * 1.3) * 3.0) * 0.5 + 0.5;
	float band = smoothstep(0.35, 0.65, strata);
	vec3 col = mix(COLOR.rgb * 0.62, COLOR.rgb * vec3(1.18, 1.05, 0.98), band);
	col *= 0.86 + 0.24 * noise3(lp * 7.0);
	float up = clamp(normalize(wn).y, 0.0, 1.0);
	float m = smoothstep(0.68, 0.9, up + (noise3(lp * 2.4) - 0.5) * 0.4) * moss_amount;
	float speck = step(0.8, noise3(lp * 16.0)) * m;
	ALBEDO = mix(col, moss * (0.8 + 0.4 * noise3(lp * 9.0)), m);
	ROUGHNESS = mix(0.82, 0.96, m);
	EMISSION = moss_glow * speck * night * 1.6;
}

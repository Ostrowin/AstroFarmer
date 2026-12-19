// Woda Bagien Mgieł: jedna płaszczyzna na Y = 0, nieprzezroczysta (mętna woda), a głębokość pod spodem
// czytana z tekstury wysokości terenu. "Czytanie bagna":
//   płycizna - brunatna, matowa, z plamami rzęsy i kożuchem przy brzegach, drobne zmarszczki,
//   głębia   - prawie czarna i gładka jak lustro (odbicia ekranowe SSR z Environment), bez rzęsy.
// Nocą kożuch świeci zielono-turkusowo (glony), więc płycizny widać i po zmroku.
// (Sprawdzone 2026-11-21: własne odbicie w shaderze, tylko dla pikseli wody, kosztuje tyle samo co SSR, bo wymaga
// kopii obrazu i głębi sceny, a wygląda słabiej. Zostaje SSR.)
shader_type spatial;
render_mode specular_schlick_ggx;

uniform sampler2D height_tex : filter_linear;
uniform float extent = 256.0;
uniform float cell = 2.0;
uniform float samples = 257.0;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 c_shallow : source_color = vec3(0.1, 0.08, 0.035);
uniform vec3 c_deep : source_color = vec3(0.006, 0.011, 0.01);
uniform vec3 c_scum : source_color = vec3(0.2, 0.3, 0.05);
// Nastrój (MarshMood): przerywana świecąca linia brzegu i kolor odbić.
uniform vec3 c_line : source_color = vec3(0.0);
uniform vec3 c_mirror : source_color = vec3(0.5);
uniform vec3 c_algae : source_color = vec3(0.3, 1.0, 0.65);
// 0 = dzień, 1 = noc (ustawia skrypt wyprawy).
#include "res://art/materials/common.gdshaderinc"

varying vec3 wp;

float n(vec2 p, float meters) {
	return texture(noise_tex, p / meters).r;
}

float depth_at(vec2 xz) {
	vec2 uv = ((xz + extent) / cell + 0.5) / samples;
	return max(0.0, -texture(height_tex, uv).r);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wp.xz;
	float depth = depth_at(p);
	// Linia brzegu: woda kończy się na gładkiej, poszarpanej szumem krzywej głębokości (z tekstury wysokości),
	// a nie na kanciastej krawędzi trójkątów, gdzie siatka terenu (2 m) przecina taflę. Pod spodem widać mokre błoto.
	float edge = 0.03 + 0.07 * n(p * 1.3 + 3.0, 2.3) + 0.03 * n(p * 4.0 + 7.0, 1.1);
	if (depth < edge) {
		discard;
	}
	float deep = smoothstep(0.3, 1.1, depth);
	// Rzęsa: plamy na płyciźnie i pas przy brzegu, z drobnych kropek.
	float patches = smoothstep(0.5, 0.64, n(p + 11.0, 41.0));
	float shore = 1.0 - smoothstep(edge, edge + 0.3, depth);
	float scum = max(patches * 0.9, shore * 0.85) * (1.0 - deep);
	float speck = smoothstep(0.42, 0.62, n(p * 7.0 + 13.0, 9.0));
	float s = clamp(scum * (0.35 + 0.9 * speck), 0.0, 1.0);

	vec3 col = mix(c_shallow * (0.85 + 0.3 * n(p, 6.0)), c_deep, deep);
	// Tuż przy brzegu woda w kolorze mokrego błota (miękkie przejście w ziemię).
	col = mix(vec3(0.06, 0.05, 0.035), col, smoothstep(edge, edge + 0.12, depth));
	col = mix(col, c_scum * (0.75 + 0.5 * n(p, 2.5)), s);
	ALBEDO = col;
	ROUGHNESS = mix(mix(0.4, 0.02, deep), 0.85, s);
	SPECULAR = mix(0.25, 0.5, deep);

	// Zmarszczki tylko na płyciźnie: dwie warstwy szumu przesuwane w czasie.
	vec2 t1 = vec2(TIME * 0.31, TIME * 0.17);
	vec2 t2 = vec2(-TIME * 0.21, TIME * 0.27);
	float e = 0.35;
	float h0 = n(p + t1, 3.0) + n(p * 1.7 + t2, 2.2);
	float hx = n(p + vec2(e, 0.0) + t1, 3.0) + n((p + vec2(e, 0.0)) * 1.7 + t2, 2.2);
	float hz = n(p + vec2(0.0, e) + t1, 3.0) + n((p + vec2(0.0, e)) * 1.7 + t2, 2.2);
	float k = 0.9 * (1.0 - deep) * (1.0 - s);
	vec3 nw = normalize(vec3(-(hx - h0) / e * k, 1.0, -(hz - h0) / e * k));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);

	// Glony gasną tuż przy brzegu (inaczej jasny pas odcinał się od ciemnej ziemi kanciastą krawędzią).
	float glow = s * speck * smoothstep(0.03, 0.15, depth) * (0.3 + 0.7 * smoothstep(0.55, 0.75, n(p + 5.0, 3.0)));
	// Lustro: poza rzęsą woda odbija niebo w kolorze blasku.
	METALLIC = 0.75 * (1.0 - s);
	ALBEDO = mix(ALBEDO, c_mirror, 0.6 * (1.0 - s) * smoothstep(edge, edge + 0.3, depth));
	ROUGHNESS = mix(ROUGHNESS, 0.06, 0.7 * (1.0 - s));
	// Linia brzegu: cienki pas tuż przy krawędzi, porwany szumem; łagodnie oddycha.
	float broken = smoothstep(0.5, 0.62, n(p + 21.0, 13.0)) * smoothstep(0.35, 0.5, n(p * 3.0 + 2.0, 7.0));
	float line = (1.0 - smoothstep(0.0, 0.018, abs(depth - edge - 0.015))) * broken * (0.8 + 0.2 * sin(TIME * 0.9 + p.x * 0.5 + p.y * 0.3));
	EMISSION = c_algae * s * (0.08 + glow * 0.5) + c_line * line * 2.2;
}

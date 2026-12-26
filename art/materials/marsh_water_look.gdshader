// Nowy wygląd shadera marsh_water.gdshader; podmienia go Stylize. Lustro, odbicia, głębia, zasięg płycizny i linia brzegu
// są takie same. Inna jest tylko rzęsa: duże, okrągłe placki w dwóch bliskich odcieniach, a między nimi spokojna woda,
// żeby było widać lilie, pijawki i łęgi.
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
// Głębia we własnym kolorze (MarshMood.BLUE_DEEP) zamiast w kolorze lustra. 0 = kolor lustra.
uniform vec3 c_deep_own : source_color = vec3(0.0);
uniform float deep_own : hint_range(0.0, 1.0) = 0.0;
// 0 = dzień, 1 = noc (ustawia skrypt wyprawy).
#include "res://art/materials/common.gdshaderinc"
#include "res://art/materials/look.gdshaderinc"

varying vec3 wp;

float n(vec2 p, float meters) {
	return texture(noise_tex, p / meters).r;
}

float depth_at(vec2 xz) {
	vec2 uv = ((xz + extent) / cell + 0.5) / samples;
	return max(0.0, -texture(height_tex, uv).r);
}

// Okrągłe placki rzęsy na siatce z rozrzutem. Zwraca x = odległość od brzegu placka w metrach (ujemna w środku), y = odcień.
// `grow` 0..1: ile rzęsy może tu rosnąć (promień placków).
vec2 pads(vec2 p, float size, float grow, float seed) {
	vec2 best = vec2(10.0, 0.0);
	vec2 cell_id = floor(p / size);
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			vec2 id = cell_id + vec2(float(i), float(j));
			float h = hash(id + seed);
			vec2 c = (id + 0.5 + (vec2(hash(id + seed + 7.0), hash(id + seed + 13.0)) - 0.5) * 0.7) * size;
			float r = size * (0.2 + 0.5 * h) * grow * step(0.25, h);
			float d = length(p - c) - r;
			if (d < best.x) {
				best = vec2(d, hash(id + seed + 3.0));
			}
		}
	}
	return best;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wp.xz;
	float depth = depth_at(p);
	// Linia brzegu: woda kończy się na gładkiej, poszarpanej szumem krzywej głębokości (z tekstury wysokości),
	// a nie na kanciastej krawędzi trójkątów, gdzie siatka terenu (2 m) przecina taflę. Pod spodem widać mokre błoto.
	float edge = 0.03 + 0.1 * n(p + 3.0, 6.0);
	if (depth < edge) {
		discard;
	}
	float deep = smoothstep(0.3, 1.1, depth);
	// Rzęsa: plamy na płyciźnie i pas przy brzegu, z drobnych kropek.
	float patches = smoothstep(0.5, 0.64, n(p + 11.0, 41.0));
	float shore = 1.0 - smoothstep(edge, edge + 0.3, depth);
	float scum = max(patches * 0.9, shore * 0.85) * (1.0 - deep);
	// Placki: duże i małe, lekko nieregularne, z miękkim brzegiem. Bliżej brzegu i w środku płycizny większe.
	vec2 q = p + (vec2(n(p + 31.0, 4.0), n(p + 47.0, 4.5)) - 0.5) * 0.9;
	float grow = smoothstep(0.05, 0.75, scum);
	vec2 big = pads(q, 4.2, grow, 0.0);
	vec2 small = pads(q + 2.0, 1.9, grow * 0.85, 40.0);
	vec2 pad = big.x < small.x ? big : small;
	float s = (1.0 - smoothstep(-0.1, 0.08, pad.x)) * step(0.02, scum);
	float tone = mix(0.86, 1.08, pad.y) * (0.88 + 0.24 * n(p, 3.5)) + 0.16 * smoothstep(-0.35, -0.08, pad.x);

	vec3 col = mix(c_shallow * (0.9 + 0.2 * n(p, 21.0)), c_deep, deep);
	// Głębia: szerokie, spokojne pasma w dwóch bliskich odcieniach, wolno płyną, żeby tafla nie wyglądała jak trawa.
	// Plamy są prawie okrągłe w świecie: z wysokości oczu perspektywa spłaszcza je w poziome smugi z każdej strony.
	float band = n(p + vec2(TIME * 0.16, TIME * 0.07), 30.0) * 0.75 + n(p * 1.3 + vec2(-TIME * 0.1, 40.0), 17.0) * 0.25;
	band = (smoothstep(0.38, 0.52, band) + smoothstep(0.55, 0.68, band) - 1.0) * deep * (1.0 - s);
	// Tuż przy brzegu woda ciemniejsza (miękkie przejście w ziemię).
	col = mix(c_shallow * 0.6, col, smoothstep(edge, edge + 0.12, depth));
	col = mix(col, c_scum * tone, s);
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
	float k = 0.05 * (1.0 - deep) * (1.0 - s);
	vec3 nw = normalize(vec3(-(hx - h0) / e * k, 1.0, -(hz - h0) / e * k));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);

	// Glony gasną tuż przy brzegu (inaczej jasny pas odcinał się od ciemnej ziemi kanciastą krawędzią).
	float glow = s * smoothstep(0.03, 0.15, depth) * 0.45 * tone;
	// Lustro: poza rzęsą woda odbija niebo w kolorze blasku.
	// Płycizna jest matowa, a głębia gładka jak lustro, więc widać, gdzie można brodzić.
	METALLIC = mix(0.4, 0.75, deep) * (1.0 - s);
	ALBEDO = mix(ALBEDO, mix(c_mirror, c_deep_own, deep_own * deep * 0.85), mix(0.1, 0.6, deep) * (1.0 - s) * smoothstep(edge, edge + 0.3, depth));
	ALBEDO *= 1.0 + band * 0.2;
	ROUGHNESS = mix(ROUGHNESS, 0.06, mix(0.2, 0.7, deep) * (1.0 - s));
	// Linia brzegu: wszędzie tej samej szerokości (w metrach, z nachylenia dna), więc na płaskim nie rozlewa się w plamy.
	float broken = smoothstep(0.5, 0.62, n(p + 21.0, 13.0));
	float slope = length(vec2(depth_at(p + vec2(0.7, 0.0)), depth_at(p + vec2(0.0, 0.7))) - depth) / 0.7;
	float line = (1.0 - smoothstep(0.05, 0.16, abs(depth - edge - 0.015) / max(slope, 0.03))) * broken * smoothstep(0.04, 0.09, slope) * (0.8 + 0.2 * sin(TIME * 0.9 + p.x * 0.5 + p.y * 0.3));
	// Kręgi na wodzie wokół brodzącego farmera.
	float away = length(p - player_pos.xz);
	float ring = 0.0;
	if (player_pos.y < 0.05 && away < 1.6) {
		float wave = fract(TIME * 0.5);
		ring = (1.0 - smoothstep(0.03, 0.09, abs(away - 0.42))) * 0.7
			+ (1.0 - smoothstep(0.03, 0.09, abs(away - 0.42 - wave))) * (1.0 - wave) * 0.5;
	}
	// Własny kolor płycizny: żółte słońce nie zmienia jej w kolor ziemi.
	vec3 body = c_shallow * (1.0 - deep) * (1.0 - s) * smoothstep(edge, edge + 0.12, depth) * 0.45;
	body += c_deep_own * deep_own * deep * (1.0 - s) * 0.5 * (1.0 + band * 0.35);
	// Woda ciemnieje razem z krainą: jasność bierze ze światła z góry, które ustawia LandLook.
	float daylight = clamp(dot(look_up, vec3(0.3, 0.59, 0.11)) * 1.6, 0.0, 1.0);
	EMISSION = (body + c_mirror * ring * 0.35) * max(daylight, 0.12) + c_algae * s * (0.08 + glow * 0.5) * max(daylight, 0.3) + c_line * line * 1.3 * max(daylight, 0.2);
	EMISSION += look_wave(wp, mix(0.3, 1.0, s));  // nocna fala od kroków: rzęsa mocno, goła woda słabo
}

// Cień na wodzie jest słabszy niż na lądzie. Słońce odbija się tylko od gładkiej wody.
void light() {
	float lit = LIGHT_IS_DIRECTIONAL ? mix(0.55, 1.0, ATTENUATION) : ATTENUATION;
	DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.0) * lit * LIGHT_COLOR / PI;
	float gloss = 1.0 - ROUGHNESS;
	SPECULAR_LIGHT += pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), 8.0 + 500.0 * gloss * gloss) * gloss * SPECULAR_AMOUNT * ATTENUATION * LIGHT_COLOR;
}

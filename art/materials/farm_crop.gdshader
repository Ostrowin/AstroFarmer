// Uprawy farmy w nowym wyglądzie (tools/farm_models/crops.gd): kolor z wierzchołków, miękkie plamy farby, jeden przebieg.
// COLOR.a cień przy ziemi, UV.x świecenie części, UV.y ile zmienia złota mutacja, UV2 = (kierunek pazura, 1 dla pazura Snappera).
// UV2 = (siła, -1): żar w środku Boomshrooma, (kierunek, 2): płat jego kapelusza; oba zmienia parametr heat.
// Stan rośliny w parametrach egzemplarza. Złota krawędź dojrzałej rośliny jest tutaj, więc nie trzeba drugiej nakładki.
shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://art/materials/common.gdshaderinc"
#include "res://art/materials/look.gdshaderinc"

#include "res://art/materials/farm_crop_shape.gdshaderinc"

varying vec3 op;
varying float slit;

void vertex() {
	op = VERTEX;
	slit = UV2.y < -0.5 ? UV2.x : 0.0;
	crop_shape(VERTEX, NORMAL, UV2, TIME);
}

void fragment() {
	vec3 t = texture(look_paint_tex, op.xz * 0.9 + op.y * vec2(0.75, -0.5) + phase).rgb;
	vec3 col = mix(COLOR.rgb, vec3(1.0, 0.55, 0.04) * (0.75 + 1.2 * dot(COLOR.rgb, vec3(0.3, 0.59, 0.11))), golden * UV.y);
	col *= mix(vec3(0.66, 0.52, 0.72), vec3(1.0), smoothstep(0.36, 0.6, t.r * 0.8 + t.b * 0.2));
	col = mix(col, mix(vec3(dot(col, vec3(0.3, 0.59, 0.11))), vec3(0.62, 0.42, 0.24), 0.65), dry * 0.75);
	AO = COLOR.a;
	ROUGHNESS = 1.0;
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 p = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 eye = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	ALBEDO = look_land(col, 0.4);
	EMISSION = ALBEDO * look_ambient(n) * AO + look_edge(n, eye, ALBEDO) * 0.6 + look_wave(p, 0.5);
	// Nocą rosnące rośliny są lekko rozjaśnione: podlana we własnym kolorze, sucha blada, więc widać różnicę.
	EMISSION += (col + vec3(0.02, 0.025, 0.03)) * night * (1.0 - ripe) * mix(0.42, 0.5, dry);
	float pulse = 0.55 + 0.45 * sin(TIME * 2.2 + phase * 6.2832);
	EMISSION += col * UV.x * mix(0.25, 2.0, night) * (0.8 + 0.2 * pulse);
	EMISSION += (col * mix(0.4, 1.0, night) + mix(col, vec3(1.0), 0.55) * smoothstep(0.45, 1.25, p.y) * mix(0.75, 0.35, night)) * glowing * (0.8 + 0.2 * pulse);
	if (slit > 0.01) {
		// Trzy kroki żaru: ciemna czerwień, pomarańcz, prawie biały.
		float beat = 0.8 + 0.2 * sin(TIME * mix(2.0, 16.0, heat));
		vec3 ember = heat < 0.5 ? mix(vec3(0.62, 0.02, 0.015), vec3(1.0, 0.24, 0.02), heat * 2.0) : mix(vec3(1.0, 0.24, 0.02), vec3(1.5, 1.0, 0.36), heat * 2.0 - 1.0);
		// Plamy żaru i ciemniejszy brzeg: kula ma objętość, a nie jest płaską plamą.
		ember *= mix(vec3(0.72, 0.42, 0.25), vec3(1.0), smoothstep(0.36, 0.6, t.r)) * mix(0.6, 1.1, clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0));
		EMISSION += ember * slit * beat;
	}
	EMISSION += vec3(1.0, 0.62, 0.14) * pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0) * ripe * (0.4 + 0.6 * pulse) * mix(0.5, 0.75, night);
}

void light() {
	LOOK_LIGHT(0.25)
}

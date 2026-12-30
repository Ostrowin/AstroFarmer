// Szeroka trawa farmy w nowym wyglądzie (FarmLook): kolor czubka w kolorze egzemplarza, kolor dołu w jego danych.
// Na polach z uprawami i budowlami trawy nie ma, a na sąsiednich jest niska (cell_map).
shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://art/materials/common.gdshaderinc"
#include "res://art/materials/look.gdshaderinc"

uniform sampler2D cell_map : repeat_disable, filter_nearest, hint_default_black;  // 1 piksel = 1 pole siatki, 1 = zajęte, 0,5 = tuż przy uprawie
uniform float cell_half = 192.0;  // połowa boku mapy pól w metrach
uniform vec4 night_tint : source_color = vec4(0.0);  // nocny odcień trawy krainy, alfa = siła (łąka: żółta trawa nie robi się oliwkowa)
uniform float night_tips = 0.0;   // nocą w dwóch, trzech wielkich plamach świecą same końcówki źdźbeł
uniform vec3 night_tips_color : source_color = vec3(0.2, 0.95, 0.82);
uniform float paint = 0.45;       // 0 = bez plam farby (kępy z daleka)

varying float h;
varying vec3 tip;
varying vec3 root;
varying float lit;

float taken(vec2 p) {
	return textureLod(cell_map, (floor(p) + 0.5 + cell_half) / (cell_half * 2.0), 0.0).r;
}

// Dwie, trzy wielkie miękkie plamy w kadrze, które prawie stoją w miejscu. Ten sam wzór w farm_grass i farm_ground.
float glow_patch(vec2 p) {
	return smoothstep(0.3, 0.85, sin(p.x * 0.13 + 0.4 + TIME * 0.02) * sin(p.y * 0.115 + 1.34 - TIME * 0.015));
}

void vertex() {
	h = UV.y;
	tip = COLOR.rgb;
	root = INSTANCE_CUSTOM.rgb;
	vec3 base = MODEL_MATRIX[3].xyz;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 off = vec3(sin(TIME * 1.3 + world.x * 0.5 + world.z * 0.4), 0.0, cos(TIME * 1.1 + world.z * 0.5)) * 0.05 * h * h * wind_strength;
	vec3 push = player_push(base, 0.9);
	off += (push * 0.4 - vec3(0.0, 0.2, 0.0) * length(push)) * h;
	float near = max(max(taken(base.xz + vec2(0.45, 0.0)), taken(base.xz - vec2(0.45, 0.0))), max(taken(base.xz + vec2(0.0, 0.45)), taken(base.xz - vec2(0.0, 0.45))));
	float own = taken(base.xz);
	lit = night_tips > 0.0 ? night_tips * night * glow_patch(base.xz) * (0.7 + 0.3 * sin(base.x * 2.1 + base.z * 1.7)) : 0.0;
	// Pola wokół uprawy (0,5): trawa niska i miętowa, żeby było widać ziemię i roślinę.
	float beside = step(0.25, own) * (1.0 - step(0.75, own));
	near = beside > 0.5 ? 1.3 : step(0.75, near);
	tip = mix(tip, vec3(0.051, 0.604, 0.314), beside * 0.85);
	root = mix(root, vec3(0.009, 0.255, 0.216), beside * 0.85);
	VERTEX = (VERTEX + inverse(mat3(MODEL_MATRIX)) * off) * (1.0 - 0.5 * near) * (1.0 - step(0.75, own));
}

void fragment() {
	vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	NORMAL = normalize(mix(NORMAL, up, 0.65));
	vec3 col = mix(root, tip, smoothstep(0.0, 0.85, h));
	col = mix(col, night_tint.rgb * (0.35 + dot(col, vec3(0.3, 0.59, 0.11))), night_tint.a * night * (1.0 - 0.6 * smoothstep(0.7, 1.0, h)));
	AO = mix(0.55, 1.0, h);
	// Skrót LOOK_FRAGMENT: jeden kierunek plam zamiast trzech, bo trawa zakrywa samą siebie wiele razy.
	vec3 p = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (paint > 0.0) {
		col = look_paint_lite(col, p, 3.0, paint);
	}
	ALBEDO = look_land(col, 1.0);
	EMISSION = ALBEDO * look_ambient(n) * AO + look_edge(n, (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz, ALBEDO) * 0.3
		+ look_wave(p, mix(0.4, 2.2, smoothstep(0.1, 1.1, p.y - player_pos.y)) * clamp(dot(ALBEDO, vec3(0.3, 0.59, 0.11)) * 7.0, 0.1, 1.0));
	EMISSION += night_tips_color * lit * smoothstep(0.55, 1.0, h);
	ROUGHNESS = 1.0;
}

void light() {
	LOOK_LIGHT(0.6)
}

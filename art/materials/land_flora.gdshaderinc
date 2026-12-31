// Wspólna treść land_flora.gdshader i land_ribbon.gdshader. LAND_CURTAIN włącza części potrzebne tylko na łące,
// więc pozostałe rośliny i krainy za nie nie płacą.
#include "res://art/materials/common.gdshaderinc"
#include "res://art/materials/look.gdshaderinc"

uniform vec4 low[6] : source_color;
uniform vec4 high[6] : source_color;
uniform bool lite = false;      // z daleka: mniej odczytów tekstury
uniform float push = 0.0;       // odginanie od farmera
uniform float night_tips = 0.0;  // nocne świecenie dolnego brzegu koron, jednym przygaszonym kolorem; oddycha powoli
uniform float night_boost = 1.0; // ile razy mocniej świecą nocą stałe miejsca (UV2.x), np. spód drzewa-meduzy
uniform vec2 breathe = vec2(0.0);  // kapelusz meduzy: wysokość, siła

#ifdef LAND_CURTAIN
uniform vec4 night_shade : source_color = vec4(0.0);  // nocny kolor nieświecącej części i jego siła; miodowe wstęgi bez tego robią się oliwkowe
uniform float curtain = 0.0;     // promień prześwitu przed kamerą w metrach, 0 = wyłączony
uniform float edge_night = 0.0;  // nocna poświata na krawędzi: odcina ciemne sylwetki od ciemnego tła
#define LAND_EDGE (0.8 + edge_night * night)
#else
#define LAND_EDGE 0.8
#endif

varying vec3 tone;
varying vec3 moss;
varying vec3 extra;  // mech, świecenie, prześwit
varying float tips;

void vertex() {
	int part = int(UV.x + 0.5);
	tone = mix(low[part].rgb, high[part].rgb, COLOR.r);
	moss = mix(low[5].rgb, high[5].rgb, COLOR.r);
	extra = vec3(COLOR.g, UV2);
	tips = night_tips > 0.0 && UV2.y > 0.5 ? smoothstep(0.62, 0.46, COLOR.r) : 0.0;
	mat3 m = mat3(MODEL_MATRIX);
	float phase = NODE_POSITION_WORLD.x * 0.71 + NODE_POSITION_WORLD.z * 1.13;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 off = vec3(sin(TIME * 0.9 + phase + VERTEX.y * 0.35), 0.0, cos(TIME * 0.7 + phase * 1.3 + VERTEX.y * 0.3)) * UV.y;
	off += vec3(sin(TIME * 2.3 + world.x * 1.9), cos(TIME * 2.0 + world.z * 1.7), 0.0) * UV.y * 0.22;
	off *= wind_strength;
	if (push > 0.0) {
		off += player_push(world, 1.3) * push * smoothstep(0.0, 1.0, VERTEX.y);
	}
	VERTEX.xz *= 1.0 + sin(TIME * 1.1 + phase) * breathe.y * smoothstep(breathe.x * 0.75, breathe.x, VERTEX.y);
	VERTEX += off * m / dot(m[0], m[0]);
#ifdef LAND_CURTAIN
	if (curtain > 0.0 && COLOR.b > 0.0 && player_pos.y > -500.0) {
		// Odległość w poziomie od odcinka kamera - farmer (i trochę za nim). Unosi się cała wstęga, bez przezroczystości.
		vec2 cam = MAIN_CAM_INV_VIEW_MATRIX[3].xz;
		vec2 to = player_pos.xz - cam;
		float gap = length(to);
		if (gap < 12.0) {
			to *= 1.0 + 1.2 / max(gap, 0.1);
			float d = length(world.xz - cam - to * clamp(dot(world.xz - cam, to) / max(dot(to, to), 0.01), 0.0, 1.0));
			VERTEX.y += COLOR.b * 16.0 * 0.72 * (1.0 - smoothstep(curtain, curtain * 1.9, d));
		}
	}
#endif
}

void fragment() {
	if (!FRONT_FACING && extra.z > 0.01) {
		NORMAL = -NORMAL;  // liście mają normalną całej korony, z obu stron taką samą
	}
	ALBEDO = tone;
	if (extra.x > 0.02) {
		vec2 at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz;
		ALBEDO = mix(tone, moss, smoothstep(0.42, 0.58, extra.x + (texture(look_paint_tex, at / 3.0).r - 0.5) * 0.7));
	}
#ifdef LAND_CURTAIN
	ALBEDO = mix(ALBEDO, night_shade.rgb * (0.35 + dot(ALBEDO, vec3(0.3, 0.59, 0.11))), night_shade.a * night * (1.0 - smoothstep(0.0, 0.35, extra.y)));
#endif
	AO = COLOR.a;
	ROUGHNESS = 1.0;
	EMISSION = tone * extra.y * mix(0.12, 1.5 * night_boost, night);
	if (tips > 0.01) {
		EMISSION += high[1].rgb * 0.5 * tips * night_tips * night * (0.75 + 0.25 * sin(TIME * 0.6 + NODE_POSITION_WORLD.x));
	}
	if (lite) {
		LOOK_FRAGMENT_LITE(3.0, 0.38, 0.3, 0.0)
	} else {
		LOOK_FRAGMENT(3.0, 0.42, 0.3, LAND_EDGE)
	}
}

void light() {
	LOOK_LIGHT(extra.z)
}

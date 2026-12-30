// Ziemia łąki w nowym wyglądzie: miód w wielkich plamach farby i jasne polany z ostrym, postrzępionym brzegiem.
// Mapę łat i polan maluje MeadowLook. Sposób malowania jak w farm_ground.gdshader.
shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://art/materials/common.gdshaderinc"
#include "res://art/materials/look.gdshaderinc"

uniform sampler2D land_map : repeat_disable, filter_linear_mipmap_anisotropic;  // R polana (0,5 = brzeg), G odcień, B różowe łaty, A morskie
uniform float land_size;  // bok mapy w metrach
uniform vec3 c_honey : source_color = vec3(0.66, 0.43, 0.17);
uniform vec3 c_light : source_color = vec3(0.75, 0.53, 0.24);
uniform vec3 c_deep : source_color = vec3(0.53, 0.32, 0.14);
uniform vec3 c_pink : source_color = vec3(0.60, 0.36, 0.20);
uniform vec3 c_teal : source_color = vec3(0.50, 0.40, 0.20);
uniform vec3 c_glade : source_color = vec3(0.78, 0.67, 0.50);
uniform vec3 c_glade_light : source_color = vec3(0.85, 0.76, 0.60);
uniform vec3 c_glade_edge : source_color = vec3(0.63, 0.43, 0.26);

// Dalej, niż sięgają kępy trawy, ziemia dostaje ich kolory, żeby dal wyglądała jak łąka, a nie jak pustynia.
uniform vec3 c_grass : source_color = vec3(0.80, 0.56, 0.20);
uniform vec3 c_grass_pink : source_color = vec3(0.76, 0.34, 0.42);
uniform vec3 c_grass_teal : source_color = vec3(0.24, 0.56, 0.52);
uniform vec2 grass_far = vec2(34.0, 58.0);  // metry: od kiedy i gdzie w pełni

uniform vec3 c_night : source_color = vec3(0.34, 0.27, 0.68);  // nocą miód ciemnieje w granat i fiolet, a nie w oliwkę
// Mgłę ziemia liczy sama: u podnóża wzgórz rzadsza, ku górze gęstsza. Wartości ze środowiska podaje co klatkę MeadowLook.
uniform vec3 fog_color = vec3(0.8, 0.65, 0.4);
uniform vec4 fog_range = vec4(20.0, 116.0, 0.94, 0.9);  // początek, koniec, siła, krzywa

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Za mapą, na wzgórzach, zostaje sam miód, bez smug od brzegu.
	vec4 m = mix(texture(land_map, wp.xz / land_size + 0.5), vec4(0.0, 0.5, 0.0, 0.0), smoothstep(0.455, 0.495, max(abs(wp.x), abs(wp.z)) / land_size));
	vec3 a = texture(look_paint_tex, wp.xz / 19.0).rgb;
	vec3 b = texture(look_paint_tex, wp.zx / 5.1 + 0.37).rgb;
	float k = a.r * 0.62 + b.r * 0.28 + b.b * 0.10 + (m.g - 0.5) * 0.4;
	vec3 col = mix(c_honey, c_deep, 1.0 - smoothstep(0.42, 0.455, k));
	col = mix(col, c_light, smoothstep(0.55, 0.585, k));
	float rough = (a.r - 0.5) * 0.5 + (b.r - 0.5) * 0.35;
	col = mix(col, c_pink, smoothstep(0.46, 0.56, m.b + rough) * 0.55);
	col = mix(col, c_teal, smoothstep(0.46, 0.56, m.a + rough) * 0.5);
	float carpet = smoothstep(grass_far.x, grass_far.y, length(VERTEX));
	if (carpet > 0.0) {
		vec3 g = mix(c_grass, c_grass_pink, smoothstep(0.46, 0.56, max(m.b, smoothstep(0.55, 0.6, a.b) * 0.6) + rough));
		g = mix(g, c_grass_teal, smoothstep(0.46, 0.56, m.a + rough));
		col = mix(col, g * mix(0.72, 1.06, smoothstep(0.4, 0.6, b.r)), carpet * 0.85);
	}
	// Wzgórza: te same łaty, tylko większe, i szerokie smugi różowej i miodowej trawy.
	float hill = smoothstep(1.0, 9.0, wp.y);
	if (hill > 0.0) {
		vec3 w = texture(look_paint_tex, wp.xz / 95.0 + 0.2).rgb;
		vec3 far = mix(c_deep, c_light * 1.08, smoothstep(0.43, 0.5, w.r));
		far = mix(far, vec3(0.62, 0.17, 0.2), smoothstep(0.53, 0.56, texture(look_paint_tex, vec2(wp.x + wp.z, wp.y * 2.2 + wp.x) / 120.0).r) * 0.6);
		col = mix(col, far, hill * 0.85);
	}
	float d = m.r + (a.r - 0.5) * 0.1 + (b.r - 0.5) * 0.13;
	vec3 pc = mix(c_glade, c_glade_light, smoothstep(0.5, 0.54, k + (d - 0.6) * 0.2));
	pc = mix(c_glade_edge, pc, smoothstep(0.515, 0.535, d));
	col = mix(col, pc, smoothstep(0.494, 0.505, d));
	col = mix(col, c_night * (0.2 + dot(col, vec3(0.3, 0.59, 0.11))), night * 0.8);
	ALBEDO = col;
	ROUGHNESS = 1.0;
	LOOK_FRAGMENT_LITE(9.0, 0.3, 1.0, 0.0)
	float away = pow(smoothstep(fog_range.x, fog_range.y, length(VERTEX)), fog_range.w) * fog_range.z;
	FOG = vec4(fog_color, min(away, mix(0.8, 0.92, smoothstep(2.0, 30.0, wp.y))));
}

void light() {
	LOOK_LIGHT(0.0)
}

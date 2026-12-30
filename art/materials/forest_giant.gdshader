// Olbrzymy lasu w nowym wyglądzie: trzon i wierzch kapelusza (scripts/fx/forest_giants.gd).
// Kolor i duże plamy są w wierzchołkach, COLOR.a = zacienienie (AO), malowanie i światło ze wspólnego look.gdshaderinc.
// wave: falowanie brzegu kapelusza, ta sama formuła co w forest_gills.gdshader.
shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;

#include "res://art/materials/common.gdshaderinc"
#include "res://art/materials/look.gdshaderinc"

uniform float wave = 0.0;
uniform float sway = 0.0;  // kołysanie roślin (m); UV.y = 0 przy ziemi, 1 na czubku
uniform float paint_size = 4.0;
uniform float paint = 0.6;
uniform float land = 0.6;  // ile koloru krainy; bursztynowe półki mało, żeby nie zfioletowiały
uniform float hair = 0.0;  // cienkie nici: najmniejszy promień na metr odległości
uniform float pale = 0.0;  // jedwab: rozjaśnienie, żeby fioletowy cień go nie zjadł; nocą słabsze
uniform float grain = 0.0;  // trzony: pionowe smugi farby (UV.x wokół, UV.y w górę)
// Pleśń jaskiń: UV.x = ile jej tu może rosnąć (0..1), brzeg rozlewa szum. Miękka plama na skale, nie osobne bryłki.
uniform float mold = 0.0;
uniform vec3 mold_bright : source_color = vec3(0.17, 0.77, 0.8);
uniform vec3 mold_deep : source_color = vec3(0.03, 0.2, 0.3);
uniform float moss = 0.0;  // kopce jaskiń: duże łaty morskiego mchu na wierzchach, z wyraźnym brzegiem
uniform float strata = 0.0;  // skała jaskiń: szerokie malowane pasy warstw, w pikselach, nie w wierzchołkach

void vertex() {
	// MultiMesh nie poprawia normalnych przy nierównej skali (trzon: 2 m grubości, 30 m wysokości).
	vec3 stretch = vec3(dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz), dot(MODEL_MATRIX[2].xyz, MODEL_MATRIX[2].xyz));
	NORMAL = normalize(NORMAL / stretch);
	if (sway > 0.0) {
		vec3 o = MODEL_MATRIX[3].xyz;
		VERTEX.xz += vec2(sin(TIME * 1.1 + o.x * 0.35 + o.z * 0.2), cos(TIME * 0.8 + o.z * 0.3)) * sway * UV.y * UV.y * wind_strength;
	}
	if (hair > 0.0 && UV.x > 0.0) {
		// Nić o promieniu UV.x (m) nie robi się na ekranie cieńsza niż `hair`: z daleka nie migocze.
		float away = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
		VERTEX += NORMAL * max(hair * away - UV.x, 0.0);
		VERTEX += vec3(sin(TIME * 0.9 + VERTEX.x * 0.3), 0.6 * sin(TIME * 0.6 + VERTEX.z * 0.3), cos(TIME * 0.7 + VERTEX.z * 0.3)) * 0.07 * UV.y * wind_strength;
	}
	if (wave > 0.0) {
		float phase = hash(MODEL_MATRIX[3].xz) * 6.2831;
		float r = length(VERTEX.xz);
		VERTEX.y += sin(TIME * 0.7 + atan(VERTEX.z, VERTEX.x + 1e-5) * 3.0 + phase) * wave * r * r;
	}
}

void fragment() {
	ALBEDO = COLOR.rgb * mix(1.0, COLOR.a, strata * 0.6);
	if (grain > 0.0) {
		vec3 g = texture(look_paint_tex, vec2(UV.x * 2.0, UV.y * 0.35)).rgb;
		ALBEDO *= mix(1.0, mix(0.55, 1.3, smoothstep(0.35, 0.65, g.r * 0.7 + g.b * 0.3)), grain);
	}
	if (strata > 0.0) {
		vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float bend = texture(look_paint_tex, w.xz * 0.03).r * 1.6;
		float layer = texture(look_paint_tex, vec2(w.y * 0.16 + bend * 0.16, (w.x + w.z) * 0.012)).r;
		float patches = texture(look_paint_tex, vec2(w.x + w.z, w.y * 1.4) * 0.07).g;
		ALBEDO *= mix(1.0, mix(0.8, 1.2, smoothstep(0.38, 0.62, layer * 0.75 + patches * 0.25)), strata);
		// Płyty skalne widoczne z bliska: każda komórka szumu ma własny ton, a między nimi jest ciemniejsze pęknięcie.
		vec3 f = pow(abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), vec3(4.0));
		f /= f.x + f.y + f.z;
		float cells = texture(look_paint_tex, w.zy * vec2(0.1, 0.16) + bend * 0.05).g * f.x + texture(look_paint_tex, w.xz * 0.12).g * f.y
			+ texture(look_paint_tex, w.xy * vec2(0.1, 0.16) + bend * 0.05).g * f.z;
		ALBEDO *= mix(1.0, mix(0.75, 1.15, smoothstep(0.3, 0.7, cells)), strata * 0.8);
		// Jasność według kształtu: wierzchy półek jasne, spody i nawisy ciemne.
		float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
		ALBEDO *= mix(1.0, mix(0.4, 1.5, smoothstep(-0.55, 0.75, up)), strata);
	}
	if (moss > 0.0) {
		vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
		// Dwie jasności bryły: wierzchy i boki, bez smug pośrodku.
		ALBEDO *= mix(0.8, 1.7, smoothstep(0.25, 0.6, up));
		float grow = smoothstep(0.0, 0.7, up) * 0.4 + (texture(look_paint_tex, w.xz * 0.03).r - 0.5) * 1.3;
		ALBEDO = mix(ALBEDO, vec3(0.02, 0.3, 0.22) * mix(0.8, 1.25, smoothstep(0.4, 0.9, up)), smoothstep(0.3, 0.35, grow) * moss);
	}
	if (mold > 0.0 && UV.x > 0.02) {
		vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 k = pow(abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), vec3(3.0));
		k /= k.x + k.y + k.z;
		// Miękki, gruby nalot: szerokie języki spływają po skale i zlewają się, brzeg jest zaokrąglony, bez płomyków.
		float tongue = texture(look_paint_tex, w.zy * vec2(0.15, 0.07)).r * k.x + texture(look_paint_tex, w.xz * 0.12).r * k.y + texture(look_paint_tex, w.xy * vec2(0.15, 0.07)).r * k.z;
		float spots = texture(look_paint_tex, w.zy * 0.16 + 0.4).r * k.x + texture(look_paint_tex, w.xz * 0.16 + 0.4).r * k.y + texture(look_paint_tex, w.xy * 0.16 + 0.4).r * k.z;
		float grow = UV.x * 1.45 + (tongue - 0.5) * 1.3 + (spots - 0.5) * 0.5 + (1.0 - COLOR.a) * 0.2;
		float film = smoothstep(0.5, 0.6, grow);
		// Grubość: tuż przy brzegu ciemny rowek, potem jaśniejszy wałek i matowy środek.
		float core = smoothstep(0.54, 0.95, grow);
		float breath = 0.5 + 0.5 * sin(TIME * 0.6 + spots * 9.0);
		ALBEDO = mix(ALBEDO, mix(mold_deep, mold_bright * 0.62, core), film);
		EMISSION = mold_bright * mold * film * (0.1 + 0.9 * core) * (0.8 + 0.3 * breath) * mix(1.0, 0.45, smoothstep(7.0, 22.0, length(VERTEX)));
	}
	AO = COLOR.a;
	ROUGHNESS = 1.0;
	LOOK_FRAGMENT(paint_size, paint, land, 0.8)
	EMISSION += COLOR.rgb * COLOR.rgb * COLOR.a * pale * mix(1.0, 0.25, clamp(wave_color.a * 1.6, 0.0, 1.0));
}

void light() {
	LOOK_LIGHT(0.0)
}

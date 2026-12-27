// Olbrzymy lasu w nowym wyglądzie: trzon i wierzch kapelusza (tools/forest_models/giants.gd).
// Kolor i duże plamy są w wierzchołkach, COLOR.a = zacienienie (AO), malowanie i światło ze wspólnego look.gdshaderinc.
// wave: falowanie brzegu kapelusza, ta sama formuła co w forest_gills.gdshader.
shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;

#include "res://art/materials/common.gdshaderinc"
#include "res://art/materials/look.gdshaderinc"

uniform float wave = 0.0;
uniform float paint_size = 4.0;
uniform float paint = 0.6;
uniform float grain = 0.0;  // trzony: pionowe smugi farby (UV.x wokół, UV.y w górę)
uniform float strata = 0.0;  // skała jaskiń: szerokie malowane pasy warstw, w pikselach, nie w wierzchołkach

void vertex() {
	// MultiMesh nie poprawia normalnych przy nierównej skali (trzon: 2 m grubości, 30 m wysokości).
	vec3 stretch = vec3(dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz), dot(MODEL_MATRIX[2].xyz, MODEL_MATRIX[2].xyz));
	NORMAL = normalize(NORMAL / stretch);
	if (wave > 0.0) {
		float phase = hash(MODEL_MATRIX[3].xz) * 6.2831;
		float r = length(VERTEX.xz);
		VERTEX.y += sin(TIME * 0.7 + atan(VERTEX.z, VERTEX.x + 1e-5) * 3.0 + phase) * wave * r * r;
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	if (grain > 0.0) {
		vec3 g = texture(look_paint_tex, vec2(UV.x * 2.0, UV.y * 0.35)).rgb;
		ALBEDO *= mix(1.0, mix(0.55, 1.3, smoothstep(0.35, 0.65, g.r * 0.7 + g.b * 0.3)), grain);
	}
	if (strata > 0.0) {
		vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float bend = texture(look_paint_tex, w.xz * 0.03).r * 1.6;
		float layer = texture(look_paint_tex, vec2(w.y * 0.16 + bend * 0.16, (w.x + w.z) * 0.012)).r;
		float patches = texture(look_paint_tex, vec2(w.x + w.z, w.y * 1.4) * 0.07).g;
		ALBEDO *= mix(1.0, mix(0.45, 1.6, smoothstep(0.38, 0.62, layer * 0.75 + patches * 0.25)), strata);
	}
	AO = COLOR.a;
	ROUGHNESS = 1.0;
	LOOK_FRAGMENT(paint_size, paint, 0.6, 0.8)
}

void light() {
	LOOK_LIGHT(0.0)
}

// Budynki farmy w nowym wyglądzie: kolor z wierzchołków, miękkie plamy farby, ciepłe światło ganku (tools/farm_models).
// UV.x kołysanie czubka, UV.y słoje drewna, UV2.x gładkość, UV2.y dach (mało światła lampy, nocą chłodny brzeg).
// lit: 0 dzień, 1 noc.
shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://art/materials/common.gdshaderinc"
#include "res://art/materials/look.gdshaderinc"
varying vec3 op;
varying vec3 on;
varying float roof;
uniform float lit;
// Blask portalu na bramie: środek tarczy, promień (0 = budynek bez portalu).
uniform vec4 portal = vec4(0.0);
void vertex() {
	op = VERTEX;
	on = NORMAL;
	roof = UV2.y;
	// UV.x = ile kołysze się czubek dachu
	VERTEX.x += UV.x * UV.x * sin(TIME * 0.9) * 0.10 * wind_strength;
	VERTEX.z += UV.x * UV.x * sin(TIME * 0.67 + 1.0) * 0.07 * wind_strength;
}
void fragment() {
	vec3 w = pow(abs(normalize(on)), vec3(4.0));
	w /= w.x + w.y + w.z;
	// UV.y: 1 = słoje drewna wzdłuż wysokości, 0 = okrągłe plamy
	vec3 q = op * mix(vec3(0.2), vec3(0.5, 0.1, 0.5), UV.y);
	vec3 t = texture(look_paint_tex, q.zy).rgb * w.x + texture(look_paint_tex, q.xz).rgb * w.y + texture(look_paint_tex, q.xy).rgb * w.z;
	// UV2.x = jak gładki jest materiał: dach i drewno mają miękkie plamy, złoto i słupki prawie żadnych.
	vec3 deep = COLOR.rgb * mix(vec3(0.6, 0.45, 0.64), vec3(0.93, 0.88, 0.86), UV2.x);
	float k = smoothstep(0.38, 0.60, t.r * 0.88 + t.b * 0.12);
	ALBEDO = mix(deep, COLOR.rgb, k) * mix(0.96, 1.04, t.b);
	AO = COLOR.a;
	ROUGHNESS = 1.0;
	// Jak LOOK_FRAGMENT(1.6, 0.35, 0.6, 0.8), ale nocna fala od kroków ledwo barwi dom: ma zostać ciepły.
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 p = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ALBEDO = look_land(look_paint(ALBEDO, p - NODE_POSITION_WORLD, n, 3.0, 0.15), 0.6);
	EMISSION += ALBEDO * look_ambient(n) * AO + look_edge(n, (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz, ALBEDO) * 0.8 + look_wave(p, 0.12);
	// Nocą chłodny brzeg od nieba, żeby kapelusz nie zniknął na tle gór.
	EMISSION += vec3(0.09, 0.24, 0.55) * pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.6) * roof * lit + ALBEDO * vec3(0.03, 0.03, 0.05) * roof * lit;
	if (portal.w > 0.0) {
		// Najbliższy punkt tarczy: im bliżej i im bardziej ścianka patrzy w jej stronę, tym mocniejszy blask.
		vec2 flat_at = op.xy - portal.xy;
		vec3 to = vec3(portal.xy + flat_at * min(1.0, portal.w / max(length(flat_at), 0.001)), portal.z) - op;
		float far = length(to);
		float shine = clamp(dot(normalize(on), to / max(far, 0.001)) * 0.3 + 0.7, 0.0, 1.0) / (1.0 + far * far * 1.6);
		shine *= mix(0.6, 1.0, lit);
		EMISSION += (ALBEDO * 2.6 + vec3(0.0, 0.07, 0.09)) * shine;
	}
}
void light() {
	vec3 before = DIFFUSE_LIGHT;
	LOOK_LIGHT(0.0)
	// Lampa stoi pod dachem i nie rzuca cienia, więc dach bierze z niej tylko trochę.
	if (!LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT = mix(DIFFUSE_LIGHT, before, roof);
	}
}

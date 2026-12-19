// Wspólny shader detali Mroźnych Szczytów (FrostGen, PeaksProps). Jak marsh_prop.gdshader: kolor z koloru
// wierzchołków, świecenie z alfy koloru (maska) i z UV.x, ruch każdego egzemplarza w swoim rytmie, a do tego:
//   snow_cover - śnieg na powierzchniach zwróconych w górę (w świecie, więc działa przy każdym obrocie),
//   night      - świecenie słabe w dzień, mocne nocą (ustawia PeaksProps.set_night),
//   dangle     - zwisanie wzdłuż UV.x (dzwoneczki szklanych drzew), sway - kołysanie od nasady.
shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_disabled;

uniform vec3 albedo : source_color = vec3(1.0);
uniform float roughness = 0.75;
uniform bool glows = false;
uniform vec3 glow_color : source_color = vec3(1.0, 0.6, 0.2);
uniform float strength_day = 0.2;
uniform float strength_night = 1.5;
#include "res://art/materials/common.gdshaderinc"
uniform float pulse = 0.35;
uniform float pulse_speed = 0.6;
uniform float size_ref = 1.0;
uniform float sway = 0.0;
uniform float sway_speed = 0.8;
uniform float dangle = 0.0;
uniform float rim_strength = 0.3;
uniform float snow_cover = 0.0;
uniform vec3 snow_color : source_color = vec3(0.72, 0.77, 0.85);  // jak c_snow w peaks_floor

varying float phase;
varying vec3 wnorm;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	phase = fract(sin(dot(origin.xz, vec2(12.9898, 78.233))) * 43758.5453) * 6.2831;
	float t = TIME;
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), vec3(0.3, 0.2, 0.93)));
	vec3 side2 = cross(vec3(0.0, 1.0, 0.0), side);
	if (sway > 0.0) {
		float h = clamp(VERTEX.y / size_ref, 0.0, 1.5);
		float k = h * h;
		float gust = sin(t * sway_speed + phase) * 0.7 + sin(t * sway_speed * 2.3 + phase * 1.7) * 0.3;
		float flutter = sin(t * 3.1 + dot(VERTEX, vec3(4.0, 3.0, 5.0)) + phase) * 0.15;
		VERTEX += (side * (gust + flutter) + side2 * sin(t * sway_speed * 0.7 + phase * 2.1) * 0.5) * sway * k;
	}
	if (dangle > 0.0) {
		float u = clamp(UV.x, 0.0, 1.0);
		float w = sin(t * 1.3 + phase + VERTEX.x * 0.7 + VERTEX.z * 0.5);
		float w2 = sin(t * 2.1 + phase * 1.3 + VERTEX.y * 0.9);
		VERTEX += (side * w + side2 * w2 * 0.5) * dangle * u * u;
	}
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 col = albedo * max(COLOR.rgb, vec3(0.0));
	// Biel z wierzchołków (zaspy, czapy śniegu) w tonie śniegu na ziemi, żeby nie przepalała się w słońcu.
	col *= mix(vec3(1.0), vec3(0.56, 0.61, 0.69), smoothstep(0.7, 0.82, min(COLOR.r, min(COLOR.g, COLOR.b))));
	if (snow_cover > 0.0) {
		float up = abs(wnorm.y) * sign(wnorm.y + 0.0001);
		col = mix(col, snow_color, smoothstep(0.55, 0.8, up) * snow_cover);
	}
	ALBEDO = col;
	ROUGHNESS = roughness;
	RIM = rim_strength;
	RIM_TINT = 0.4;
	if (glows) {
		float breath = 0.5 + 0.5 * sin(TIME * pulse_speed + phase) * sin(TIME * pulse_speed * 0.37 + phase * 3.0);
		float p = 1.0 - pulse + pulse * 2.0 * breath;
		EMISSION = glow_color * mix(strength_day, strength_night, night) * p * COLOR.a;
	}
}

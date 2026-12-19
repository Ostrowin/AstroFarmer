// Lód Mroźnych Szczytów (sople, seraki, szklane drzewa, bryła wokół robota). Bez przezroczystości (taniej
// i bez kłopotów z kolejnością rysowania): gładki połysk, chłodny odcień, który ciemnieje "w głąb" (patrząc
// prostopadle widać ciemniejszy środek, przy krawędziach jasny odblask jak od nieba), drobne pęknięcia
// i pęcherzyki w kilku warstwach pod powierzchnią (paralaksa: przesuwają się przy ruchu kamery), nocą lekko świeci błękitem (maska: alfa koloru wierzchołka). Śnieg na wierzchu
// z koloru wierzchołka (biały) albo z `snow_cover` wg normalnej w świecie.
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform vec3 albedo : source_color = vec3(0.62, 0.84, 0.97);
uniform vec3 deep_color : source_color = vec3(0.12, 0.36, 0.6);
uniform float roughness = 0.08;
uniform vec3 glow_color : source_color = vec3(0.35, 0.8, 1.0);
uniform float strength_day = 0.05;
uniform float strength_night = 0.4;
#include "res://art/materials/common.gdshaderinc"
uniform float snow_cover = 0.0;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

varying vec3 wp;
varying vec3 wnorm;

// Szum w bryle: trzy rzuty mieszane wg normalnej, żeby wzór nie rozciągał się w pasy na pionowych ścianach.
float vol(vec3 q, float freq, vec3 w) {
	return texture(noise_tex, q.zy * freq).r * w.x + texture(noise_tex, q.xz * freq + 0.3).r * w.y + texture(noise_tex, q.xy * freq + 0.6).r * w.z;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float tex = texture(noise_tex, wp.xz * 0.3 + wp.y * 0.11).r;
	// Promień patrzenia w głąb bryły (załamany w stronę normalnej).
	vec3 v_w = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 ray = refract(-v_w, wnorm, 0.77);
	float dist = length(CAMERA_POSITION_WORLD - wp);
	float near = 1.0 - smoothstep(25.0, 55.0, dist);
	vec3 w3 = pow(abs(wnorm), vec3(4.0));
	w3 /= w3.x + w3.y + w3.z;
	vec3 q2 = wp + ray * 0.9;
	float core = vol(q2, 0.16, w3);
	vec3 col = mix(albedo, deep_color * albedo * 1.6, facing * (0.5 + 0.5 * smoothstep(0.3, 0.65, core)));
	float cracks = 0.0;
	if (near > 0.0) {
		// Pęknięcia jak tafle w środku (izolinie szumu na dwóch głębokościach) i drobne bąble.
		for (int i = 1; i >= 0; i--) {
			vec3 q = wp + ray * (0.08 + 0.35 * float(i));
			float c = vol(q + float(i) * 3.7, 0.2, w3);
			float crack = 1.0 - smoothstep(0.003, 0.016, abs(c - 0.5));
			float b = i == 0 ? smoothstep(0.7, 0.75, vol(q, 1.3, w3)) : 0.0;
			cracks = max(cracks, crack * near * (1.0 - 0.45 * float(i)));
			col = mix(col, vec3(0.88, 0.96, 1.0), max(crack * 0.5, b * 0.35) * near * (1.0 - 0.45 * float(i)));
		}
	}
	col *= 0.9 + 0.2 * tex;
	vec3 vc = COLOR.rgb;
	float white = smoothstep(0.92, 1.0, min(vc.r, min(vc.g, vc.b)));
	col = mix(col * vc, vec3(0.48, 0.555, 0.69), white);
	if (snow_cover > 0.0) {
		col = mix(col, vec3(0.48, 0.555, 0.69), smoothstep(0.6, 0.85, wnorm.y) * snow_cover);
	}
	ALBEDO = col;
	ROUGHNESS = mix(roughness, 0.7, white);
	SPECULAR = 0.75;
	RIM = 0.6 * (1.0 - white);
	RIM_TINT = 0.2;
	EMISSION = glow_color * mix(strength_day, strength_night, night) * COLOR.a * (1.0 - white)
		* (0.35 + 0.75 * smoothstep(0.3, 0.7, 1.0 - core) + 0.6 * cracks + 0.35 * (1.0 - facing));
}

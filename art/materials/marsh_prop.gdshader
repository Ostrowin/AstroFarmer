// Wspólny shader modeli Bagien Mgieł (art/models/marsh/*.glb, z tools/blender/marsh_props.py).
// Jak forest_prop.gdshader: kolor z koloru wierzchołków, świecenie z alfy koloru (maska) i z UV,
// ruch każdego egzemplarza w swoim rytmie (faza z pozycji w świecie), a do tego:
//   dangle - zwisanie wzdłuż UV.x (brody mchu: U = 0 przy gałęzi, 1 na końcu pasma),
//   hang   - zwisanie liczone z wysokości w modelu (pasma wierzby i krople na ich końcach ruszają się razem):
//            im niżej pod `hang_top`, tym mocniej (do `hang_len` m w dół),
//   bob    - kołysanie na wodzie w górę i w dół (lilie).
shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_disabled;

uniform vec3 albedo : source_color = vec3(1.0);
uniform float roughness = 0.75;
uniform bool glows = false;
uniform vec3 glow_color : source_color = vec3(1.0, 0.6, 0.2);
uniform float strength_in = 1.0;
uniform float strength_out = 1.0;
uniform float pulse = 0.35;
uniform float pulse_speed = 0.6;
uniform float pulse_travel = 0.0;  // > 0: fala światła płynie wzdłuż UV.x (blizny olbrzymów)
// Ruch.
uniform vec3 grow_axis = vec3(0.0, 1.0, 0.0);
uniform float size_ref = 1.0;
uniform float sway = 0.0;
uniform float sway_speed = 0.8;
uniform float dangle = 0.0;
uniform float hang = 0.0;
uniform float hang_top = 10.0;
uniform float hang_len = 8.0;
uniform float bob = 0.0;
uniform float wriggle = 0.0;       // pijawki: fala na boki wzdłuż ciała (oś Z modelu), wierzch garbi się
uniform float wriggle_speed = 8.0;
uniform float rim_strength = 0.3;

varying float phase;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	phase = fract(sin(dot(origin.xz, vec2(12.9898, 78.233))) * 43758.5453) * 6.2831;
	float t = TIME;
	vec3 side = normalize(cross(grow_axis, vec3(0.3, 0.2, 0.93)));
	vec3 side2 = cross(grow_axis, side);
	if (sway > 0.0) {
		float h = clamp(dot(VERTEX, grow_axis) / size_ref, 0.0, 1.5);
		float k = h * h;
		float gust = sin(t * sway_speed + phase) * 0.7 + sin(t * sway_speed * 2.3 + phase * 1.7) * 0.3;
		float flutter = sin(t * 3.1 + dot(VERTEX, vec3(4.0, 3.0, 5.0)) + phase) * 0.15;
		VERTEX += (side * (gust + flutter) + side2 * sin(t * sway_speed * 0.7 + phase * 2.1) * 0.5) * sway * k;
	}
	if (dangle > 0.0) {
		float u = clamp(UV.x, 0.0, 1.0);
		float w = sin(t * 0.9 + phase + VERTEX.x * 0.7 + VERTEX.z * 0.5);
		float w2 = sin(t * 1.7 + phase * 1.3 + VERTEX.y * 0.9);
		VERTEX += (side * w + side2 * w2 * 0.5) * dangle * u * u;
	}
	if (hang > 0.0) {
		float k = pow(clamp((hang_top - VERTEX.y) / hang_len, 0.0, 1.0), 1.4);
		float w = sin(t * 0.7 + phase + VERTEX.x * 0.35 + VERTEX.z * 0.25);
		float w2 = sin(t * 1.3 + phase * 1.7 + VERTEX.z * 0.4);
		VERTEX += (vec3(1.0, 0.0, 0.3) * w + vec3(-0.3, 0.0, 1.0) * w2 * 0.6) * hang * k;
	}
	if (wriggle > 0.0) {
		float w = sin(VERTEX.z * 11.0 + t * wriggle_speed + phase);
		VERTEX.x += w * wriggle;
		VERTEX.y += abs(cos(VERTEX.z * 11.0 + t * wriggle_speed + phase)) * wriggle * 0.5;
	}
	if (bob > 0.0) {
		VERTEX.y += sin(t * 0.8 + phase + VERTEX.x * 0.6) * bob;
	}
}

void fragment() {
	ALBEDO = albedo * max(COLOR.rgb, vec3(0.0));
	ROUGHNESS = roughness;
	RIM = rim_strength;
	RIM_TINT = 0.4;
	if (glows) {
		float breath = 0.5 + 0.5 * sin(TIME * pulse_speed + phase) * sin(TIME * pulse_speed * 0.37 + phase * 3.0);
		if (pulse_travel > 0.0) {
			breath = 0.5 + 0.5 * sin(TIME * pulse_speed - UV.x * pulse_travel + phase);
		}
		float p = 1.0 - pulse + pulse * 2.0 * breath;
		EMISSION = glow_color * mix(strength_in, strength_out, clamp(UV.x, 0.0, 1.0)) * p * COLOR.a;
	}
}

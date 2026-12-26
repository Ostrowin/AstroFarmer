// Nowy wygląd (look.gdshaderinc) shadera marsh_prop.gdshader; podmienia go Stylize. Ruch i świecenie są takie same,
// zmienia się światło i malowanie. Kolor krainy i prześwit materiału: MarshProps.LOOK.
shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;

#include "res://art/materials/common.gdshaderinc"
#include "res://art/materials/look.gdshaderinc"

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
uniform float part = 0.0;          // wielkie liście: tyle metrów od kamery liść się ugina pod kadr, żeby go nie zasłonić
uniform float look_size = 4.0;     // plama farby w metrach
uniform float look_land_k = 1.0;   // kolor krainy: 1 otoczenie, 0.5 stwory, 0 akcenty
uniform float look_through = 0.5;  // prześwit pod światło

// Stwory: kolor z wierzchołków zamieniony na dwie duże plamy (ciemna sierść i jaśniejszy znak ostrzegawczy). Próg z jasności koloru.
uniform float coat = 0.0;
uniform vec3 coat_lo : source_color = vec3(0.2);
uniform vec3 coat_hi : source_color = vec3(0.8);
uniform vec2 coat_edge = vec2(0.05, 0.2);
uniform float coat_glow = 0.0;     // nocą znak słabo świeci

// Noc: słabo świeci tylko koniec rośliny (UV.x od tip_from do 1). W dzień wave_color.a = 0 i nic nie świeci.
uniform float tip_glow = 0.0;
uniform float tip_day = 0.0;                          // ile tego świecenia zostaje w dzień (pałki na czerwonym bagnie)
uniform float tip_from = 0.8;
uniform float tip_rim = 0.0;                          // cienka jasna krawędź na całym kształcie (szpony ostrzegające przed pijawkami)
uniform vec4 moss_tint : source_color = vec4(0.0);    // zielony nalot na kościach w kolorze krainy (alfa 1 = włączone)
uniform float tip_mask = 0.0;                         // świeci miejsce z alfą w kolorze wierzchołka (pas na grzbiecie pijawki)
uniform vec4 tip_color : source_color = vec4(0.0);    // alfa 0 = kolor nocnej fali krainy, 1 = własny (akcent)

uniform float far_dark = 0.0;                         // z daleka jasna rzecz staje się ciemną, zieloną sylwetką (żebra na tle tarczy)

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
	if (part > 0.0 && !IN_SHADOW_PASS) {
		vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float near = 1.0 - smoothstep(part * 0.45, part, distance(w, CAMERA_POSITION_WORLD));
		float ground = MODEL_MATRIX[3].y - 0.4;
		w.y = mix(w.y, min(w.y, ground), near);
		VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	}
	if (bob > 0.0) {
		VERTEX.y += sin(t * 0.8 + phase + VERTEX.x * 0.6) * bob;
	}
}

void fragment() {
	ALBEDO = albedo * max(COLOR.rgb, vec3(0.0));
	ALBEDO = mix(ALBEDO, moss_tint.rgb, smoothstep(0.0, 0.08, COLOR.g - max(COLOR.r, COLOR.b)) * moss_tint.a);
	ROUGHNESS = roughness;
	float mark = 0.0;
	if (coat > 0.0) {
		mark = smoothstep(coat_edge.x, coat_edge.y, dot(COLOR.rgb, vec3(0.3, 0.59, 0.11)));
		ALBEDO = mix(ALBEDO, mix(coat_lo, coat_hi, mark), coat);
	}
	if (glows) {
		float breath = 0.5 + 0.5 * sin(TIME * pulse_speed + phase) * sin(TIME * pulse_speed * 0.37 + phase * 3.0);
		if (pulse_travel > 0.0) {
			breath = 0.5 + 0.5 * sin(TIME * pulse_speed - UV.x * pulse_travel + phase);
		}
		float p = 1.0 - pulse + pulse * 2.0 * breath;
		EMISSION = glow_color * mix(strength_in, strength_out, clamp(UV.x, 0.0, 1.0)) * p * COLOR.a;
	}
	if (coat > 0.0) {
		// z daleka stwór jest jaśniejszy, żeby mgła go nie zjadła; nocą świeci sam znak
		// nocą ciemne grzbiety trzyma cienka krawędź w kolorze stwora, najmocniejsza od góry
		float back = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.2) * (0.35 + 0.65 * clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y + 0.35, 0.0, 1.0));
		EMISSION += (mix(coat_lo, coat_hi, 0.12) * 1.1 + 0.02) * back * wave_color.a;
		float away = smoothstep(7.0, 22.0, length(VERTEX));
		EMISSION += coat_hi * mark * coat_glow * max(wave_color.a, 0.25 + 0.75 * away) + ALBEDO * (away * 0.3 + smoothstep(20.0, 34.0, length(VERTEX)) * 0.9) * mix(1.0, 0.27, wave_color.a);
	}
	float tip_k = max(wave_color.a, tip_day);
	if (tip_glow > 0.0 && tip_k > 0.0) {
		float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0) * tip_rim;
		EMISSION += mix(wave_color.rgb, tip_color.rgb, tip_color.a) * tip_k * tip_glow * max(max(smoothstep(tip_from, 1.0, UV.x), rim), smoothstep(0.5, 1.0, COLOR.a * 6.0) * tip_mask);
	}
	if (far_dark > 0.0) {
		float far = smoothstep(14.0, 42.0, length(VERTEX)) * far_dark;
		ALBEDO *= mix(vec3(1.0), vec3(0.16, 0.3, 0.24), far);
		EMISSION *= 1.0 - far;
	}
	LOOK_FRAGMENT(look_size, 1.0, look_land_k, 0.8)
}

void light() {
	LOOK_LIGHT(look_through)
}

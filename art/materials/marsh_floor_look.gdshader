// Nowy wygląd (look.gdshaderinc) shadera marsh_floor.gdshader; podmienia go Stylize. Ten sam układ stref (błoto, mokry
// brzeg, kępy, kurhan, arena, ślady wleczenia), ale bez drobnego wzoru: jedyny rysunek to duże plamy farby.
shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;

#include "res://art/materials/common.gdshaderinc"
#include "res://art/materials/look.gdshaderinc"

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 c_mud : source_color = vec3(0.11, 0.09, 0.05);
uniform vec3 c_wet : source_color = vec3(0.06, 0.05, 0.035);
uniform vec3 c_moss : source_color = vec3(0.11, 0.15, 0.06);
uniform vec3 c_sedge : source_color = vec3(0.3, 0.29, 0.13);
uniform vec3 c_sphagnum : source_color = vec3(0.32, 0.09, 0.06);
uniform vec3 c_dry : source_color = vec3(0.36, 0.31, 0.16);
uniform vec3 c_heather : source_color = vec3(0.22, 0.13, 0.15);
// Świecące drobiny w mchu (MarshMood): kropki w kolorze rzęsy i rzadkie iskry w kolorze akcentu.
uniform vec3 c_glow : source_color = vec3(0.0);
uniform vec3 c_spark : source_color = vec3(0.0);
uniform vec3 c_earth : source_color = vec3(0.16, 0.13, 0.09);
// Kurhan: (x, z, promień, wysokość) + kierunek kręgosłupa (wydłużenie wzdłuż niego).
uniform vec4 barrow = vec4(0.0);
uniform vec2 spine_dir = vec2(1.0, 0.0);
// Arena: (x, z, promień, dno). Ślady wleczenia: odcinki (x1, z1, x2, z2).
uniform vec4 arena = vec4(0.0);
uniform vec4 grooves[8];
uniform int groove_count = 0;

varying vec3 wp;
varying vec3 wn;

float n(vec2 p, float meters) {
	return texture(noise_tex, p / meters).r;
}

float seg_dist(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	float t = clamp(dot(p - a, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0);
	return length(p - a - ab * t);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 p = wp.xz;
	float y = wp.y;
	vec2 warp = (vec2(n(p, 29.0), n(p + 17.0, 33.0)) - 0.5) * 6.0;
	float v = n(p + warp, 23.0);
	float v2 = n(p * 1.3 + 40.0, 9.0);

	// Kępy: mech i turzyca, plamy czerwonego torfowca.
	vec3 col = mix(c_moss, c_sedge, smoothstep(0.35, 0.7, v));
	col = mix(col, c_sphagnum, smoothstep(0.66, 0.74, v2) * 0.45);

	// Kurhan: sucha trawa i wrzos (wyżej niż 1 m, w obrysie wydłużonego wzgórza).
	if (barrow.z > 0.0) {
		vec2 r = p - barrow.xy;
		vec2 sd = normalize(spine_dir);
		float along = dot(r, sd) / 1.2;
		float across = dot(r, vec2(-sd.y, sd.x)) / 0.88;
		float dk = length(vec2(along, across));
		float on_barrow = (1.0 - smoothstep(barrow.z * 0.75, barrow.z * 0.95, dk)) * smoothstep(0.6, 1.4, y);
		vec3 dry = mix(c_dry, c_heather, smoothstep(0.45, 0.65, n(p + warp, 15.0)));
		dry = mix(dry, c_earth, smoothstep(0.6, 0.75, v2) * 0.5);
		col = mix(col, dry, on_barrow);
	}

	// Strome zbocza: goła ziemia.
	float slope = 1.0 - clamp(wn.y, 0.0, 1.0);
	col = mix(col, c_earth, smoothstep(0.35, 0.6, slope));

	// Mokry brzeg i dno pod wodą.
	float wet = 1.0 - smoothstep(0.02, 0.2, y + (n(p, 3.0) - 0.5) * 0.18);
	col = mix(col, c_wet, wet);
	// miękko, bez kanciastej granicy tam, gdzie siatka terenu schodzi pod wodę
	// Tafla nie przepuszcza światła i zaczyna się na głębokości 3-13 cm, więc dno widać tylko w tej szparze przy brzegu, czasem
	// patrząc przez nią ukosem aż na głębię. Ma kolor zielonego mułu; ciemne wyglądało jak czarna szczelina pod rzęsą.
	col = mix(col, mix(c_sedge, c_moss, 0.6) * 0.9, smoothstep(-0.02, 0.03, -y) * 0.9);

	// Arena: mokre błoto na brzegu i ciemne ślady wleczenia.
	if (arena.z > 0.0) {
		float ad = length(p - arena.xy);
		float bank = 1.0 - smoothstep(arena.z + 2.0, arena.z + 7.0, ad + (n(p, 6.0) - 0.5) * 3.0);
		col = mix(col, c_wet, bank);
		float g = 0.0;
		for (int i = 0; i < groove_count; i++) {
			g = max(g, 1.0 - smoothstep(0.3, 1.2, seg_dist(p, grooves[i].xy, grooves[i].zw)));
		}
		col = mix(col, c_wet * 0.55, g);
	}

	// Świecące drobiny w mchu, tylko nocą.
	float patch_glow = smoothstep(0.52, 0.68, n(p + 61.0, 19.0)) * (1.0 - wet) * smoothstep(0.05, 0.2, y);
	if (patch_glow > 0.0) {
		vec2 cell = p * 3.2;
		vec2 id = floor(cell);
		float r1 = hash(id);
		vec2 c = fract(cell) - 0.5 - (vec2(hash(id + 7.0), hash(id + 13.0)) - 0.5) * 0.6;
		float dot_g = smoothstep(0.16, 0.02, length(c)) * step(0.45, r1);
		float pulse = 0.65 + 0.35 * sin(TIME * 0.8 + r1 * 40.0);
		EMISSION = mix(c_glow, c_spark, step(0.88, r1)) * dot_g * patch_glow * pulse * night * night * 1.3;
	}
	ALBEDO = col;
	ROUGHNESS = 0.9;
	LOOK_FRAGMENT_LITE(4.5, 1.0, 1.0, 0.0)
}

void light() {
	LOOK_LIGHT(0.0)
}

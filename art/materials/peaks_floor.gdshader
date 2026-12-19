// Ziemia Mroźnych Szczytów (wersja testowa). Maski z koloru wierzchołków (PeaksTerrain):
//   R = śnieg, G = lód (1 = szczelina), B = szlak / żwir, A = ciepło źródeł (mech, trawertyn przy basenach).
// "Czytanie gór": ciemna skała w warstwach (pewny krok), gładki śnieg z falami od wiatru i iskrami (wolniej),
// głęboki, gładki błękit lodu (ślisko), zielony mech i biało-pomarańczowy trawertyn przy źródłach (ciepło).
// Skała na stromych zboczach rzutowana z trzech stron, więc klify nie rozciągają wzoru. Bez plików tekstur.
shader_type spatial;

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 c_rock_dark : source_color = vec3(0.22, 0.2, 0.235);
uniform vec3 c_rock_light : source_color = vec3(0.46, 0.43, 0.47);
uniform vec3 c_lichen : source_color = vec3(0.78, 0.42, 0.16);
uniform vec3 c_tundra : source_color = vec3(0.52, 0.48, 0.4);
uniform vec3 c_moss_dry : source_color = vec3(0.4, 0.42, 0.36);
uniform vec3 c_scree : source_color = vec3(0.45, 0.43, 0.44);
uniform vec3 c_gravel : source_color = vec3(0.4, 0.37, 0.35);
uniform vec3 c_snow : source_color = vec3(0.93, 0.96, 1.0);
uniform vec3 c_snow_shade : source_color = vec3(0.72, 0.82, 0.96);
uniform vec3 c_ice : source_color = vec3(0.34, 0.58, 0.78);
uniform vec3 c_ice_deep : source_color = vec3(0.07, 0.24, 0.42);
uniform vec3 c_moss : source_color = vec3(0.4, 0.55, 0.24);
uniform vec3 c_trav : source_color = vec3(0.88, 0.58, 0.32);
uniform vec3 c_trav_white : source_color = vec3(0.94, 0.92, 0.86);
#include "res://art/materials/common.gdshaderinc"
// Baseny źródeł: (x, z, promień, poziom wody).
uniform vec4 pools[16];
// Dolina Kryształowych Golemów (etap 2): x, z, promień, włączona.
uniform vec4 hollow = vec4(0.0);
uniform vec3 c_crystal_a : source_color = vec3(0.62, 0.42, 0.48);
uniform vec3 c_crystal_b : source_color = vec3(0.78, 0.6, 0.42);
uniform int pool_count = 0;
uniform float sparkle = 1.0;

varying vec3 wp;
varying vec3 wn;
varying vec4 masks;

float n(vec2 p, float meters) {
	return texture(noise_tex, p / meters).r;
}

float hash_cell(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	masks = COLOR;
}

// Warstwy skały po wysokości świata (te same na całym zboczu), z szumem; trzy rzuty mieszane wg normalnej.
vec3 rock(vec3 p, vec3 nrm) {
	vec3 w = pow(abs(nrm), vec3(4.0));
	w /= (w.x + w.y + w.z);
	float nx = n(p.zy, 7.0);
	float ny = n(p.xz, 7.0);
	float nz = n(p.xy, 7.0);
	float tex = nx * w.x + ny * w.y + nz * w.z;
	float band = 0.5 + 0.5 * sin(p.y * 0.45 + tex * 4.0 + n(p.xz, 60.0) * 6.0);
	float k = clamp(0.3 + 0.25 * band + 0.45 * tex, 0.0, 1.0);
	vec3 col = mix(c_rock_dark, c_rock_light, k);
	float fine = n(p.zy * 3.0, 2.0) * w.x + n(p.xz * 3.0, 2.0) * w.y + n(p.xy * 3.0, 2.0) * w.z;
	col *= 0.85 + 0.3 * fine;
	float ln = n(p.zy, 2.5) * w.x + n(p.xz, 2.5) * w.y + n(p.xy, 2.5) * w.z;
	float lich = smoothstep(0.7, 0.76, ln) * smoothstep(0.55, 0.7, n(p.xz, 41.0));
	return mix(col, c_lichen, lich * 0.55);
}

void fragment() {
	vec2 p = wp.xz;
	float snow = clamp(masks.r, 0.0, 1.0);
	float ice = clamp(masks.g, 0.0, 1.0);
	float gravel = clamp(masks.b, 0.0, 1.0);
	float warm = clamp(masks.a, 0.0, 1.0);
	float slope = 1.0 - clamp(wn.y, 0.0, 1.0);
	float v = n(p, 23.0);
	float v2 = n(p * 1.3 + 40.0, 9.0);

	// Podłoże bez śniegu: tundra w dolinie, piarg wyżej, skała na stromym.
	vec3 ground = mix(c_tundra, c_moss_dry, smoothstep(0.45, 0.7, v2) * 0.6);
	ground *= 0.85 + 0.3 * n(p, 3.0);
	ground = mix(ground, c_scree * (0.85 + 0.3 * n(p, 2.5)), smoothstep(14.0, 40.0, wp.y));
	vec3 col = mix(ground, rock(wp, wn), smoothstep(0.12, 0.26, slope + (v - 0.5) * 0.1));
	col = mix(col, c_gravel * (0.8 + 0.4 * n(p * 2.0, 1.5)), gravel);

	// Źródła: mech, a przy basenach trawertyn (biało-pomarańczowe nacieki).
	if (warm > 0.0) {
		float near_pool = 0.0;
		for (int i = 0; i < pool_count; i++) {
			float d = length(p - pools[i].xy);
			near_pool = max(near_pool, 1.0 - smoothstep(pools[i].z + 0.8, pools[i].z + 3.5, d));
		}
		vec3 moss = c_moss * (0.75 + 0.45 * n(p, 2.0));
		vec3 trav = mix(c_trav, c_trav_white, smoothstep(0.35, 0.65, n(p, 3.0)));
		col = mix(col, mix(moss, trav, near_pool), warm);
	}

	// Dolina: różowo-złota kryształowa ziemia z jaśniejszymi żyłkami.
	if (hollow.w > 0.0) {
		float hd = length(p - hollow.xy);
		float hk = 1.0 - smoothstep(hollow.z * 0.85, hollow.z * 1.1 + (n(p * 0.5, 7.0) - 0.5) * 4.0, hd);
		vec3 cry = mix(c_crystal_a, c_crystal_b, smoothstep(0.3, 0.7, n(p, 2.0))) * (0.8 + 0.3 * n(p * 3.0, 1.5));
		float vein = smoothstep(0.47, 0.5, n(p * 0.8, 1.2)) * (1.0 - smoothstep(0.5, 0.53, n(p * 0.8, 1.2)));
		cry = mix(cry, vec3(1.0, 0.86, 0.72), vein * 0.6);
		col = mix(col, cry, hk);
	}

	// Śnieg: brzeg poszarpany szumem, w zagłębieniach chłodniejszy, fale od wiatru (sastrugi), iskry.
	float edge = snow + (n(p * 2.0, 3.0) - 0.5) * 0.5 * (1.0 - abs(snow * 2.0 - 1.0));
	float s = smoothstep(0.35, 0.6, edge);
	vec2 wd = normalize(wind_dir + vec2(0.0001));
	float along = dot(p, wd);
	float across = dot(p, vec2(-wd.y, wd.x));
	float ripple = sin(along * 1.6 + n(vec2(along, across) * 0.3, 4.0) * 9.0 + across * 0.15);
	vec3 snow_col = mix(c_snow_shade, c_snow, 0.6 + 0.4 * n(p, 11.0));
	col = mix(col, snow_col, s);
	float rough = mix(0.9, 0.62, s);
	float spec = mix(0.3, 0.45, s);
	vec3 bump = vec3(0.0);
	bump.xz += wd * ripple * 0.07 * s;
	// Odciski stóp w śniegu (TrailMap): krzywe owalne dołki w chłodnym cieniu, z wypchniętym śniegiem na brzegu;
	// wiatr zasypuje je w ok. 10 s. Na lodzie śladów nie ma.
	float tr = 0.0;
	vec2 tq = p + (vec2(n(p, 0.6), n(p + 5.0, 0.6)) - 0.5) * 0.05;
	vec2 tm = trail_map(tq) * s * (1.0 - smoothstep(0.2, 0.5, ice));
	if (tm.y > 0.002) {
		tr = tm.x;
		float e = 0.04;
		vec2 g = vec2(trail(tq + vec2(e, 0.0)) - trail(tq - vec2(e, 0.0)), trail(tq + vec2(0.0, e)) - trail(tq - vec2(0.0, e))) / (2.0 * e);
		// Wypchnięty śnieg: nierówny jaśniejszy wałek tuż za brzegiem dołka.
		float lip = smoothstep(0.35, 0.65, tm.y) * (1.0 - smoothstep(0.0, 0.35, tr)) * smoothstep(0.35, 0.6, n(p + 2.0, 0.5));
		col = mix(col, c_snow * 1.04, lip * 0.6);
		col = mix(col, c_snow_shade * vec3(0.4, 0.52, 0.8), smoothstep(0.05, 0.9, tr) * 0.9);
		bump.xz += g * 0.09 * s;
		rough = mix(rough, 0.8, tr * 0.5);
	}

	// Lód: gładki, ciemny błękit; szczeliny głęboko granatowe.
	float i_m = smoothstep(0.2, 0.5, ice);
	float deep = smoothstep(0.86, 0.98, ice);
	vec3 ice_col = mix(c_ice, c_ice_deep, deep) * (0.9 + 0.2 * n(p * 0.7, 6.0));
	float crack = smoothstep(0.48, 0.5, n(p * 1.7, 3.0)) * (1.0 - smoothstep(0.5, 0.52, n(p * 1.7, 3.0)));
	ice_col = mix(ice_col, c_snow * 0.9, crack * 0.5);
	col = mix(col, ice_col, i_m);
	rough = mix(rough, 0.06, i_m);
	spec = mix(spec, 0.8, i_m);

	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = spec;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(bump, 0.0)).xyz);
	// Iskry: drobne punkty, które błyskają pod kątem (każdy ma swój kierunek).
	vec3 cell = floor(wp * 9.0);
	float h = hash_cell(cell);
	if (h > 0.985 && sparkle > 0.0) {
		vec3 sdir = normalize(vec3(hash_cell(cell + 1.0), 1.5, hash_cell(cell + 2.0)) - vec3(0.5, 0.0, 0.5));
		vec3 vdir = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		float glint = pow(max(dot(reflect(-vdir, sdir), vec3(0.35, 0.8, 0.45)), 0.0), 40.0);
		EMISSION = vec3(0.9, 0.95, 1.0) * glint * s * (1.0 - i_m) * (1.0 - tr) * 3.0 * sparkle;
	}
}

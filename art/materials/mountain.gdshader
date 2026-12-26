shader_type spatial;
// Góry z MountainGen (tło poziomu, zawsze daleko). Jeden shader, część wybiera `part`:
//   0 skała: pasy warstw po wysokości ŚWIATA (te same warstwy na wszystkich górach pasma), falowane szumem,
//     półki warstw jako wypukłość z pochodnych (bez geometrii), mech na płaskim, ciemne zagłębienia,
//   1 muszla: żebra poprzeczne (UV.x) i pasma spiralne (UV.y), nocą świecące linie szwów,
//   2 kryształy: szkliste, jaśniejsze krawędzie, wolny puls (nocą mocno).
// Wierzchołki: COLOR.rgb kolor (liniowy), COLOR.a maska świecenia (szczeliny, żleby, szwy),
//   UV2.x zagłębienie (0 odsłonięte .. 1 głęboka szczelina), UV2.y wysokość względna (0 podnóże .. 1 szczyt).
// Mgła liczona tutaj (FOG) z parametrów środowiska (MountainGen.set_fog): w dzień tak samo jak w silniku,
// nocą rzadsza (`night_fog`), bo czarna mgła nocy zjadłaby świecenie gór 300 m dalej.
// W gęstej mgle detal jest niewidoczny: od mgły `detail_fog` (udział mgły 0..1) szumy płynnie przechodzą w średnią,
// a od detail_fog + 0.13 nie są liczone. Domyślnie 0.8 (baza, łąka, las); bagno 0.68, bo tam najbliższe góry mają
// ok. 86% mgły (pomiar na GTX 1050: góry kosztowały na bagnie 2-4,6 ms GPU, prawie wszystko w tym shaderze).

uniform int part = 0;
#include "res://art/materials/common.gdshaderinc"
#include "res://art/materials/noise_lattice.gdshaderinc"
uniform vec3 glow : source_color = vec3(0.3, 0.95, 1.0);
uniform vec3 moss : source_color = vec3(0.6, 0.86, 0.76);
uniform float moss_amount = 0.6;
uniform vec3 fog_color : source_color = vec3(0.8, 0.68, 0.86);
uniform float fog_density = 0.004;
uniform float night_fog = 0.0024;
uniform float detail_fog = 0.8;
// Blask mgły w stronę tarczy (LandLook), ten sam wzór co fog_sun_scatter silnika. Czerń = bez blasku.
uniform float own_glow = 1.0;  // siła świecenia kryształów i smug (LandLook: "mountain_glow")
uniform vec3 fog_sun = vec3(0.0);
uniform vec3 fog_sun_dir = vec3(0.0, 0.0, -1.0);
uniform float glow_power = 3.2;

varying vec3 wpos;
varying vec3 wnrm;

float fbm(vec3 p) { return lattice3(p) * 0.55 + lattice3(p * 2.03) * 0.3 + lattice3(p * 4.11) * 0.15; }

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// Wypukłość z wysokości `h` (w metrach) bez stycznych: gradient powierzchni z pochodnych ekranowych
// (Mikkelsen, "Bump Mapping Unparametrized Surfaces on the GPU"). Wszystko w przestrzeni widoku.
vec3 bump(vec3 n, vec3 pos, float h, float k) {
	vec3 dpdx = dFdx(pos);
	vec3 dpdy = dFdy(pos);
	vec3 r1 = cross(dpdy, n);
	vec3 r2 = cross(n, dpdx);
	float det = dot(dpdx, r1);
	vec3 grad = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	return normalize(abs(det) * n - grad * k);
}

void fragment() {
	float dist = length(VERTEX);
	float dens = mix(fog_density, night_fog, night);
	float fogf = 1.0 - exp(-dist * dens);
	// widoczność detalu przez mgłę: 1 = pełny detal, 0 = sama mgła (szumy nieliczone)
	float vis = 1.0 - smoothstep(detail_fog, detail_fog + 0.13, fogf);
	// metry na piksel: wysokie częstotliwości wygaszane z odległością (bez migotania na horyzoncie)
	float mpp = max(length(fwidth(wpos)), 0.001);
	float fine = 1.0 - smoothstep(0.35, 1.2, mpp);
	vec3 col = COLOR.rgb;
	vec3 e = vec3(0.0);
	float mask = COLOR.a;
	float crev = UV2.x;
	float up = wnrm.y;
	float phase = dot(NODE_POSITION_WORLD.xz, vec2(0.013, 0.021));
	// wolna fala świecenia wspinająca się po górze
	float wave = 0.6 + 0.4 * sin(TIME * 0.55 - wpos.y * 0.045 + phase * 6.0);
	float h = 0.0;
	if (part == 0) {
		// fale warstw i półki (wypukłość) zawsze: tanie i widać je najdłużej; drobne szumy (ziarno, odcienie,
		// plamy mchu, żyłki, iskry) w mgle płynnie ku średniej (0.5), przy pełnej mgle bez liczenia
		// (falowanie warstw liczone dokładnie: filtr tekstury ma 256 stopni i na długiej fali widać schodki na półkach)
		float n_w1 = noise3(vec3(wpos.xz * 0.011, 1.7));
		float n_w2 = 0.5, n_tone = 0.5, n_moss = 0.5, n_moss2 = 0.5, n_vein = 0.5, n_grain = 0.5, n_spark = 0.0;
		if (vis > 0.0) {
			n_w2 = mix(0.5, noise3(wpos * 0.045), vis);
			n_tone = mix(0.5, fbm(wpos * 0.08), vis);
			n_moss = mix(0.5, fbm(wpos * 0.05), vis);
			n_moss2 = mix(0.5, lattice3(wpos * 0.21), vis);
			n_vein = mix(0.5, lattice3(wpos * 0.06 + vec3(0.0, TIME * 0.035, 0.0)), vis);
			if (fine > 0.0) {
				n_grain = mix(0.5, fbm(wpos * 0.32), vis);
				n_spark = lattice3(wpos * 0.9) * vis;
			}
		}
		// warstwy: wysokość świata falowana szumem; każda warstwa ma własny odcień
		float warp = (n_w1 - 0.5) * 22.0 + (n_w2 - 0.5) * 5.0;
		float y = (wpos.y + warp) / 6.5;
		float id = floor(y);
		float b = fract(y);
		float tint = hash1(id + 3.0);
		col *= mix(0.8, 1.14, tint);
		col = mix(col, col * vec3(1.08, 0.94, 1.06), step(0.72, hash1(id + 11.0)) * 0.6);
		// półka warstwy: piłokształtny profil (stroma ściana i płaski wierzch) + drobne ziarno
		// z daleka (kilka pikseli na warstwę) zostają same pasy odcieni, bez wypukłości i linii: inaczej migocze
		// Koniec warstwy schodzi do zera na co najmniej 2 pikselach: skok fract() dawał w pochodnych błyszczące kreski.
		float aa = clamp(fwidth(y) * 2.5, 0.08, 0.5);
		float ledge = smoothstep(0.0, 0.35, b) * (1.0 - b * 0.3) * (1.0 - smoothstep(1.0 - aa, 1.0, b));
		h = (ledge * 1.0 + (n_grain - 0.5) * 1.6) * fine;
		float seam = (1.0 - smoothstep(0.0, 0.12, b)) * fine;
		col *= 1.0 - seam * 0.2;
		col *= 0.88 + 0.24 * n_tone;
		// mech na płaskim (półki tarasów), plamiście
		float m = smoothstep(0.58, 0.86, up + (n_moss - 0.5) * 0.45) * moss_amount * (1.0 - crev * 0.8);
		col = mix(col, moss * (0.82 + 0.3 * n_moss2), m);
		col *= 1.0 - crev * 0.5;
		// szczeliny w dzień ciemne z zabarwieniem minerału, nocą świecą (przerywane, wolno wędrujące żyłki)
		float veins = smoothstep(0.32, 0.78, mask * (0.55 + 0.9 * n_vein));
		col = mix(col, glow * 0.22, veins * 0.55);
		e = glow * veins * wave * glow_power;
		// iskry w mchu (nocą jak rozsypane światełka)
		float spark = step(0.86, n_spark) * m * fine;
		e += glow * spark * 0.8 * (0.6 + 0.4 * sin(TIME * 2.0 + wpos.x));
		ROUGHNESS = mix(0.9, 0.97, m);
	} else if (part == 1) {
		// muszla: żebra poprzeczne (asymetryczne, ostrzejsze od strony wierzchołka), pasma spiralne, szwy
		float r = fract(UV.x);
		float rib = smoothstep(0.0, 0.32, r) * (1.0 - smoothstep(0.52, 1.0, r));
		float cord = 0.5 + 0.5 * sin(UV.y * 6.2832 * 9.0);
		float grain = 0.5;
		if (vis > 0.0 && fine > 0.0) {
			grain = mix(0.5, fbm(wpos * 0.3), vis);
		}
		h = rib * 1.6 + cord * 0.35 + (grain - 0.5) * 0.8 * fine;
		col *= 0.78 + 0.3 * rib;
		// pasy koloru jak na muszli stożka (zygzaki wzdłuż żeber)
		float zig = abs(fract(UV.y * 5.0 + 0.25 * abs(fract(UV.x * 0.5) - 0.5)) - 0.5);
		col = mix(col, col * vec3(0.86, 0.72, 0.8), smoothstep(0.18, 0.12, zig) * 0.5);
		col *= 1.0 - crev * 0.45;
		// szew: kręta linia co kilka żeber (jak u amonitów), nocą świeci
		float sut = fract(UV.x / 3.0 + 0.06 * sin(UV.y * 6.2832 * 7.0) + 0.03 * sin(UV.y * 6.2832 * 19.0));
		float suture = 1.0 - smoothstep(0.0, 0.05 + mpp * 0.02, abs(sut - 0.5));
		float groove = (1.0 - rib) * mask;
		float lit = clamp(suture * 0.85 + groove * 0.5 + mask * 0.6, 0.0, 1.0);
		col = mix(col, glow * 0.3, suture * 0.35);
		e = glow * lit * wave * glow_power;
		ROUGHNESS = 0.55;
		SPECULAR = 0.6;
	} else {
		// kryształ: szkliste ścianki, jaśniejsze krawędzie, rdzeń świeci mocniej ku czubkowi
		float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		float pulse = 0.7 + 0.3 * sin(TIME * 0.9 + phase * 9.0 + UV2.y * 4.0);
		col = COLOR.rgb * 0.55;
		e = COLOR.rgb * (0.18 + f * 0.7 + UV.y * 0.35) * mix(0.45, 1.9, night) * pulse * own_glow;
		ROUGHNESS = 0.12;
		SPECULAR = 0.9;
	}
	if (part != 2) {
		NORMAL = bump(NORMAL, VERTEX, h, 1.0);
		e *= night * own_glow;
		// w dzień delikatne świecenie szczelin (obca planeta), nocą pełne
		e += glow * mask * 0.04 * (1.0 - night);
		RIM = 0.35 * (1.0 - night);
		RIM_TINT = 0.6;
	}
	ALBEDO = col;
	EMISSION = e;
	float to_sun = max(dot(normalize(wpos - CAMERA_POSITION_WORLD), fog_sun_dir), 0.0);
	FOG = vec4(fog_color + fog_sun * pow(to_sun, 8.0), fogf);
}

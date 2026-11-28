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

uniform int part = 0;
uniform float night = 0.0;
uniform vec3 glow : source_color = vec3(0.3, 0.95, 1.0);
uniform vec3 moss : source_color = vec3(0.6, 0.86, 0.76);
uniform float moss_amount = 0.75;
uniform vec3 fog_color : source_color = vec3(0.8, 0.68, 0.86);
uniform float fog_density = 0.004;
uniform float night_fog = 0.0024;
uniform float glow_power = 3.2;

varying vec3 wpos;
varying vec3 wnrm;

float hash1(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
float hash3(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float noise3(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { return noise3(p) * 0.55 + noise3(p * 2.03) * 0.3 + noise3(p * 4.11) * 0.15; }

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
		// warstwy: wysokość świata falowana szumem; każda warstwa ma własny odcień
		float warp = (noise3(vec3(wpos.xz * 0.011, 1.7)) - 0.5) * 22.0 + (noise3(wpos * 0.045) - 0.5) * 5.0;
		float y = (wpos.y + warp) / 6.5;
		float id = floor(y);
		float b = fract(y);
		float tint = hash1(id + 3.0);
		col *= mix(0.8, 1.14, tint);
		col = mix(col, col * vec3(1.08, 0.94, 1.06), step(0.72, hash1(id + 11.0)) * 0.6);
		// półka warstwy: piłokształtny profil (stroma ściana i płaski wierzch) + drobne ziarno
		float ledge = smoothstep(0.0, 0.18, b) * (1.0 - b * 0.35);
		h = ledge * 1.4 + (fbm(wpos * 0.32) - 0.5) * 1.6 * fine;
		// cienka ciemna linia na granicy warstw
		float seam = 1.0 - smoothstep(0.0, 0.07 + mpp * 0.04, b);
		col *= 1.0 - seam * 0.35;
		col *= 0.88 + 0.24 * fbm(wpos * 0.08);
		// mech na płaskim (półki tarasów), plamiście
		float m = smoothstep(0.58, 0.86, up + (fbm(wpos * 0.05) - 0.5) * 0.45) * moss_amount * (1.0 - crev * 0.8);
		col = mix(col, moss * (0.82 + 0.3 * noise3(wpos * 0.21)), m);
		col *= 1.0 - crev * 0.5;
		// szczeliny w dzień ciemne z zabarwieniem minerału, nocą świecą (przerywane, wolno wędrujące żyłki)
		float veins = smoothstep(0.32, 0.78, mask * (0.55 + 0.9 * noise3(wpos * 0.06 + vec3(0.0, TIME * 0.035, 0.0))));
		col = mix(col, glow * 0.22, veins * 0.55);
		e = glow * veins * wave * glow_power;
		// iskry w mchu (nocą jak rozsypane światełka)
		float spark = step(0.86, noise3(wpos * 0.9)) * m * fine;
		e += glow * spark * 0.8 * (0.6 + 0.4 * sin(TIME * 2.0 + wpos.x));
		ROUGHNESS = mix(0.9, 0.97, m);
	} else if (part == 1) {
		// muszla: żebra poprzeczne (asymetryczne, ostrzejsze od strony wierzchołka), pasma spiralne, szwy
		float r = fract(UV.x);
		float rib = smoothstep(0.0, 0.32, r) * (1.0 - smoothstep(0.52, 1.0, r));
		float cord = 0.5 + 0.5 * sin(UV.y * 6.2832 * 9.0);
		h = rib * 1.6 + cord * 0.35 + (fbm(wpos * 0.3) - 0.5) * 0.8 * fine;
		col *= 0.78 + 0.3 * rib;
		// pasy koloru jak na muszli stożka (zygzaki wzdłuż żeber)
		float zig = abs(fract(UV.y * 5.0 + 0.25 * abs(fract(UV.x * 0.5) - 0.5)) - 0.5);
		col = mix(col, col * vec3(0.86, 0.72, 0.8), smoothstep(0.18, 0.12, zig) * 0.5);
		col *= 1.0 - crev * 0.45;
		// szew: kręta linia co kilka żeber (jak u amonitów), nocą świeci
		float sut = fract(UV.x / 3.0 + 0.06 * sin(UV.y * 6.2832 * 7.0) + 0.03 * sin(UV.y * 6.2832 * 19.0));
		float suture = 1.0 - smoothstep(0.0, 0.05 + mpp * 0.02, abs(sut - 0.5));
		float groove = (1.0 - rib) * 0.5;
		float lit = clamp(max(suture, groove * mask) + mask * 0.8, 0.0, 1.0) * mask;
		col = mix(col, glow * 0.3, suture * mask * 0.5);
		e = glow * lit * wave * glow_power;
		ROUGHNESS = 0.55;
		SPECULAR = 0.6;
	} else {
		// kryształ: szkliste ścianki, jaśniejsze krawędzie, rdzeń świeci mocniej ku czubkowi
		float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		float pulse = 0.7 + 0.3 * sin(TIME * 0.9 + phase * 9.0 + UV2.y * 4.0);
		col = COLOR.rgb * 0.55;
		e = COLOR.rgb * (0.18 + f * 0.7 + UV.y * 0.35) * mix(0.45, 2.8, night) * pulse;
		ROUGHNESS = 0.12;
		SPECULAR = 0.9;
	}
	if (part != 2) {
		NORMAL = bump(NORMAL, VERTEX, h, 1.0);
		e *= night;
		// w dzień delikatne świecenie szczelin (obca planeta), nocą pełne
		e += glow * mask * 0.04 * (1.0 - night);
		RIM = 0.35 * (1.0 - night);
		RIM_TINT = 0.6;
	}
	ALBEDO = col;
	EMISSION = e;
	float dens = mix(fog_density, night_fog, night);
	FOG = vec4(fog_color, 1.0 - exp(-dist * dens));
}

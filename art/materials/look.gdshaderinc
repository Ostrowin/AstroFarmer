// Wspólne malowanie nowego wyglądu (docs/Wspolny_wyglad_plan.md): plamy farby, kolor krainy, światło z góry i z dołu,
// miękkie słońce z prześwitem i jasna krawędź od strony tarczy. Wzór: paint.gdshader ze scen próbnych.
//
// Jak zrobić nową wersję shadera krainy:
//   1. Skopiuj x.gdshader jako x_look.gdshader. Stary plik zostaje bez zmian. W krainie z nowym wyglądem Stylize sam
//      podmienia shader na wersję z "_look" (parametry materiału zostają) i przywraca go po wyjściu.
//   2. render_mode: usuń diffuse_toon, dodaj ambient_light_disabled, specular_disabled.
//   3. Dołącz common.gdshaderinc, a pod nim ten plik.
//   4. Ostatnia linia fragment():  LOOK_FRAGMENT(plama, siła, kolor_krainy, krawędź)
//        plama: wielkość plamy farby w metrach (trawa 3, pnie 4, ziemia 9), siła: 0 = gładko, 1 = jak w kadrach,
//        kolor_krainy: 1 = zwykły materiał, 0.5 = postać, 0 = akcent, krawędź: 0..1.
//      Czyta ALBEDO, NORMAL i AO policzone wcześniej, dodaje do EMISSION. Świecenie ustaw przed tą linią.
//      Duże powierzchnie (teren, śnieg): LOOK_FRAGMENT_LITE z tymi samymi liczbami, dwa odczyty tekstury i bez krawędzi.
//      Siła i kolor krainy mogą być parametrem materiału (uniform). Działa bez UV.
//   5. Dopisz na końcu pliku:  void light() { LOOK_LIGHT(prześwit) }   (liście i błony 0.6-1, reszta 0)

global uniform vec3 look_up;     // światło z góry (liniowe, z energią)
global uniform vec3 look_down;   // światło z dołu
global uniform vec3 look_rim;    // jasna krawędź od strony tarczy
global uniform vec4 look_tint;   // kolor krainy i jego siła
global uniform vec3 look_dir;    // w stronę tarczy
global uniform sampler2D look_paint_tex : repeat_enable, filter_linear_mipmap_anisotropic;  // R chmura, G komórki, B drobne

global uniform vec4 wave_color;  // nocna fala od kroków (NightWave): kolor i siła, 0 = dzień
global uniform mat4 wave_rings;  // cztery pierścienie: x, z, promień, siła

// Pierścień światła w punkcie świata, 0..ok. 1. Miękki, ok. 0,8 m szeroki, z nierównym brzegiem; wysoko nad ziemią gaśnie.
float look_ring(vec3 world) {
	if (wave_color.a <= 0.0) {
		return 0.0;
	}
	float rough = (sin(world.x * 1.7 + world.z * 0.9) + sin(world.z * 2.3 - world.x * 0.6)) * 0.14;
	float sum = 0.0;
	for (int i = 0; i < 4; i++) {
		vec4 r = wave_rings[i];
		float d = (length(world.xz - r.xy) - r.z + rough) / 0.45;
		sum += exp(-d * d) * r.w;
	}
	sum = min(sum, 1.5) * wave_color.a * (1.0 - smoothstep(0.8, 4.0, abs(world.y - player_pos.y)));
	if (sum > 0.004) {
		// Pas z plam farby, a nie gładka wstęga.
		vec3 t = texture(look_paint_tex, world.xz / 5.0).rgb;
		sum *= 0.12 + 1.1 * smoothstep(0.42, 0.68, t.r * 0.6 + t.b * 0.4);
	}
	return sum;
}

// Fala na czymkolwiek: EMISSION += look_wave(pozycja w świecie, siła). Trawa i rzęsa 1, ziemia 0.3.
vec3 look_wave(vec3 world, float amount) {
	return wave_color.rgb * look_ring(world) * amount;
}

// Ziemia: słaby pierścień i świecące ślady stóp.
vec3 look_wave_ground(vec3 world) {
	if (wave_color.a <= 0.0) {
		return vec3(0.0);
	}
	float print = trail(world.xz);
	return look_wave(world, 0.28) + mix(wave_color.rgb, vec3(1.0), 0.25 * print) * print * print * wave_color.a * 0.9;
}

vec3 look_strokes(vec3 col, float k, float fine, float amount) {
	return mix(col, col * mix(vec3(0.5, 0.56, 0.68), vec3(1.2, 1.18, 1.1), k) * (0.8 + 0.4 * fine), amount);
}

// Duże plamy z trzech stron świata (na żadnym zboczu się nie rozciągają), drobne jednym odczytem.
vec3 look_paint(vec3 col, vec3 p, vec3 n, float size, float amount) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 q = p / (size * 2.0);
	vec3 a = texture(look_paint_tex, q.zy).rgb * w.x + texture(look_paint_tex, q.xz).rgb * w.y + texture(look_paint_tex, q.xy).rgb * w.z;
	vec3 b = texture(look_paint_tex, (n.y > 0.6 ? p.xz : p.xz * 0.5 + p.y) / (size * 0.9) + 0.3).rgb;
	return look_strokes(col, clamp((a.r - 0.5) * 3.0 + (b.g - 0.5) * 0.9 + 0.5, 0.0, 1.0), b.b, amount);
}

// Teren: dwa odczyty z góry. Na ścianach stromszych niż ok. 60 stopni użyj zwykłej wersji.
vec3 look_paint_lite(vec3 col, vec3 p, float size, float amount) {
	vec3 a = texture(look_paint_tex, p.xz / (size * 2.0)).rgb;
	float big = texture(look_paint_tex, p.zx / (size * 5.3) + 0.4).r;
	return look_strokes(col, clamp((a.r - 0.5) * 2.4 + (big - 0.5) * 1.8 + 0.5, 0.0, 1.0), a.b, amount);
}

vec3 look_land(vec3 col, float k) {
	return mix(col, dot(col, vec3(0.3, 0.59, 0.11)) * look_tint.rgb * 1.7, look_tint.a * k);
}

vec3 look_ambient(vec3 n) {
	return mix(look_down, look_up, n.y * 0.5 + 0.5);
}

// Krawędź przechodzi przez plamy farby: na ciemnej korze jest słabsza, więc grube konary nie wyglądają jak plastik.
vec3 look_edge(vec3 n, vec3 to_eye, vec3 col) {
	float toward = max(dot(-to_eye, look_dir), 0.0);
	return look_rim * pow(1.0 - clamp(abs(dot(n, to_eye)), 0.0, 1.0), 4.0) * (0.35 + 0.65 * toward)
		* clamp(dot(col, vec3(0.3, 0.59, 0.11)) * 5.0, 0.12, 1.0);
}

// Pozycja względem węzła: na idącym stworze plamy nie płyną po skórze.
#define LOOK_FRAGMENT(size, amount, land, edge) \
	vec3 look_n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); \
	vec3 look_p = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz - NODE_POSITION_WORLD; \
	ALBEDO = look_land(look_paint(ALBEDO, look_p, look_n, size, amount), land); \
	EMISSION += ALBEDO * look_ambient(look_n) * AO + look_edge(look_n, (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz, ALBEDO) * (edge) \
		+ look_wave(look_p + NODE_POSITION_WORLD, mix(0.4, 2.2, smoothstep(0.1, 1.1, look_p.y + NODE_POSITION_WORLD.y - player_pos.y)) * clamp(dot(ALBEDO, vec3(0.3, 0.59, 0.11)) * 7.0, 0.1, 1.0));

#define LOOK_FRAGMENT_LITE(size, amount, land, edge) \
	vec3 look_w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; \
	ALBEDO = look_land(look_paint_lite(ALBEDO, look_w - NODE_POSITION_WORLD, size, amount), land); \
	EMISSION += ALBEDO * look_ambient(normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz)) * AO + look_wave_ground(look_w);

#define LOOK_LIGHT(through) \
	float look_nl = dot(NORMAL, LIGHT); \
	float look_soft = LIGHT_IS_DIRECTIONAL ? smoothstep(-0.08, 0.75, look_nl) : 0.25 + 0.75 * max(look_nl, 0.0); \
	DIFFUSE_LIGHT += (look_soft + max(-look_nl, 0.0) * 0.9 * (through)) * ATTENUATION * LIGHT_COLOR / PI;

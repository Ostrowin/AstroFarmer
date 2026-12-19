// Lód z głębią (paralaksa): powierzchnia jest jedna i nieprzezroczysta, a warstwy "pod nią" są czytane z przesunięciem
// wzdłuż promienia patrzenia, więc przy ruchu kamery głębsze ślizgają się względem płytszych. Wymaga common.gdshaderinc
// i `noise_tex`. Używa go ziemia Szczytów (lodowiec, strumień); bryły lodu mają prostszą wersję w peaks_ice.gdshader.

vec2 ice_hash2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}

// Odległość od krawędzi komórek Woronoja: proste, łamane pęknięcia (nie kręte jak grzybnia). Punkty leżą blisko
// środków komórek, więc wystarczą 4 najbliższe komórki zamiast 9 i jedno przejście zamiast dwóch.
float ice_edges(vec2 p) {
	p -= 0.5;
	vec2 c = floor(p), f = fract(p);
	vec2 a = vec2(8.0), b = vec2(8.0);
	float d1 = 64.0, d2 = 64.0;
	for (int y = 0; y <= 1; y++) {
		for (int x = 0; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 r = g + (ice_hash2(c + g) - 0.5) * 0.64 - f;
			float d = dot(r, r);
			if (d < d1) { d2 = d1; b = a; d1 = d; a = r; }
			else if (d < d2) { d2 = d; b = r; }
		}
	}
	return (d2 - d1) / (2.0 * max(length(b - a), 0.001));
}

// Kreska o szerokości `w` z miękkością piksela `aa` (te same jednostki co odległość).
float ice_line(float d, float w, float aa) {
	return (1.0 - smoothstep(w, w + aa, d)) * clamp(w / aa + 0.35, 0.0, 1.0);
}

// Zamarznięte bąble: białe krążki jeden pod drugim (ten sam słupek na kilku głębokościach).
float ice_bubbles(vec2 p, float depth_i, float aa) {
	vec2 q = p / 0.34;
	vec2 c = floor(q);
	vec2 h = ice_hash2(c + 17.0);
	vec2 at = 0.25 + 0.5 * ice_hash2(c + 5.0);
	float r = (0.07 + 0.2 * h.y) * (0.55 + 0.45 * fract(h.x * 7.0 + depth_i * 0.37));
	float d = length(fract(q) - at);
	float a = aa / 0.34;
	float disc = 1.0 - smoothstep(r - a, r + a, d);
	float ring = disc * smoothstep(r * 0.45, r, d);
	return step(h.x, 0.5) * (disc * 0.3 + ring * 0.7);
}

float ice_box(vec2 p, vec2 b, float r) {
	vec2 d = abs(p) - b + r;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r;
}

// Zatopione szczątki robotów: x = odległość od sylwetki (m, ujemna w środku), y = maska słabego światła w rdzeniu.
// Rzadko (część komórek 11 m), za każdym razem obrócone inaczej: ramię z dłonią, koło zębate albo płyta pancerza.
vec2 ice_relic(vec2 p) {
	vec2 q = p / 11.0;
	vec2 c = floor(q);
	vec2 h = ice_hash2(c + 3.0);
	if (h.x > 0.42) {
		return vec2(9.0, 0.0);
	}
	vec2 l = (fract(q) - 0.5 - (ice_hash2(c + 41.0) - 0.5) * 0.25) * 11.0;
	float a = h.y * 6.2832;
	l = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * l;
	float kind = fract(h.x * 23.0);
	float d;
	vec2 core;
	if (kind < 0.45) {
		// Ramię zgięte w łokciu i trzypalczasta dłoń.
		d = ice_box(l - vec2(-1.5, 0.0), vec2(1.15, 0.34), 0.2);
		d = min(d, length(l - vec2(-0.1, 0.0)) - 0.5);
		vec2 m = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8)) * (l - vec2(-0.1, 0.0));
		d = min(d, ice_box(m - vec2(1.3, 0.0), vec2(0.95, 0.27), 0.15));
		d = min(d, ice_box(m - vec2(2.55, 0.0), vec2(0.32, 0.42), 0.15));
		d = min(d, ice_box(m - vec2(3.2, 0.36), vec2(0.45, 0.09), 0.08));
		d = min(d, ice_box(m - vec2(3.3, 0.02), vec2(0.5, 0.09), 0.08));
		d = min(d, ice_box(m - vec2(3.15, -0.33), vec2(0.4, 0.09), 0.08));
		core = vec2(-0.1, 0.0);
	} else if (kind < 0.75) {
		// Koło zębate z trzema szprychami.
		float r = length(l);
		float t = atan(l.y, l.x);
		d = abs(r - 1.5) - 0.3 - 0.13 * smoothstep(-0.3, 0.3, sin(t * 12.0)) * step(1.5, r);
		d = min(d, r - 0.45);
		float ta = mod(t + 1.0472, 2.0944) - 1.0472;
		d = min(d, ice_box(r * vec2(cos(ta), sin(ta)) - vec2(0.8, 0.0), vec2(0.8, 0.13), 0.02));
		core = vec2(0.0);
	} else {
		// Wygięta płyta pancerza z żebrami i urwanym kablem.
		d = ice_box(l, vec2(1.7, 1.05), 0.5);
		d = max(d, 0.09 - abs(abs(l.x) - 0.75));
		d = min(d, max(abs(l.y - 0.35 * sin(l.x * 1.6)) - 0.06, abs(l.x - 2.6) - 1.1));
		core = vec2(0.2, 0.3);
	}
	return vec2(d, exp(-dot(l - core, l - core) * 38.0));
}

// Kolor lodu w punkcie `p` (świat, XZ). `slide` = przesunięcie na metr głębokości (z kierunku patrzenia), `detail` 0..1 =
// ile szczegółów (daleko 0), `aa` = wielkość piksela w metrach. Światło szczątków wraca w `glow`.
vec3 ice_depth_color(vec2 p, vec2 slide, float detail, float aa, vec3 c_top, vec3 c_deep, float relic_k, out float glow) {
	glow = 0.0;
	// Dno: duże ciemne i jasne obszary 3 m niżej, zamglona warstwa 1 m niżej.
	float bottom = texture(noise_tex, (p + slide * 3.0) / 17.0).r;
	float n1 = texture(noise_tex, p / 5.0).r;
	float n2 = texture(noise_tex, p / 7.0 + 0.2).r;
	float milky = texture(noise_tex, (p + slide * 1.0) / 6.5).r;
	vec3 col = mix(c_deep * 0.55, mix(c_deep, c_top, 0.55), smoothstep(0.3, 0.72, bottom));
	col = mix(col, c_top, smoothstep(0.42, 0.75, milky) * 0.6);
	if (relic_k > 0.0 && detail > 0.0) {
		// Ciemna sylwetka na jaśniejszym, mlecznym lodzie wokół: czyta się z daleka, ale bez ostrych szczegółów.
		vec2 rp = p + slide * 1.3;
		vec2 rel = ice_relic(rp + (vec2(n1, n2) - 0.5) * 0.22);
		float k = relic_k * detail;
		col = mix(col, mix(c_deep, c_top, 0.85), (1.0 - smoothstep(0.0, 1.8, rel.x)) * 0.7 * k);
		float body = 1.0 - smoothstep(-0.04, 0.12, rel.x);
		col = mix(col, c_deep * (0.2 + 0.25 * smoothstep(-0.3, 0.0, rel.x)), body * 0.88 * k);
		glow = rel.y * k * body;
	}
	if (detail <= 0.0) {
		return col;
	}
	// Bąble: trzy krążki w słupku, od najgłębszego.
	float patch_k = smoothstep(0.5, 0.62, texture(noise_tex, p / 13.0 + 0.37).r) * detail;
	if (patch_k > 0.0) {
		for (int i = 2; i >= 0; i--) {
			float b = ice_bubbles(p + slide * (0.16 + 0.22 * float(i)), float(i), aa);
			col = mix(col, vec3(0.78, 0.9, 0.98), b * patch_k * (0.75 - 0.2 * float(i)));
		}
	}
	// Pęknięcia: głębokie (grube, rozmyte) i płytkie. Płytkie mają ściankę: ta sama kreska niżej, coraz słabsza.
	vec2 warp = (vec2(n1, n2) - 0.5) * 0.22;
	float deep_crack = ice_line(ice_edges((p + slide * 0.9 + warp) / 4.6), 0.006, 0.02 + aa / 4.6);
	col = mix(col, mix(c_top, vec3(0.8, 0.92, 1.0), 0.45), deep_crack * 0.5 * detail);
	float broken = smoothstep(0.42, 0.56, n2) * detail;
	if (broken > 0.0) {
		float wall = ice_edges((p + slide * 0.16 + warp) / 2.3);
		col = mix(col, mix(c_top, vec3(0.8, 0.93, 1.0), 0.6), (1.0 - smoothstep(0.004, 0.06, wall)) * broken * 0.5);
		col = mix(col, vec3(0.9, 0.97, 1.0), ice_line(ice_edges((p + warp) / 2.3), 0.0028, 0.003 + aa / 2.3) * broken * 0.85);
	}
	return col;
}

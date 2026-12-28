// Niebo Bagien Mgieł (MarshMood): blask wokół wielkiej, nieruchomej tarczy, dryfujące chmury z jasnym brzegiem, nocą gwiazdy.
// Chmury i gwiazdy są liczone tylko w widoku: odbicia i światło z nieba (kostka radiance) ich nie potrzebują.
shader_type sky;

uniform vec3 top;
uniform vec3 mid;
uniform vec3 glow;
uniform vec3 disc;
uniform vec3 dir = vec3(0.0, 0.2, -1.0);
uniform float stars = 0.0;
// Próg losowania gwiazd: wyżej = mniej gwiazd.
uniform float star_cut = 0.985;
// Tarcza: cosinus jej promienia; aura: miękki blask tuż za brzegiem; sheen: szerokość rozjaśnienia nieba.
uniform float disc_cos = 0.99;
uniform float aura = 0.0;
uniform float sheen = 5.0;
// Duże, jasne kłęby (farma, łąka) zamiast cienkich smug: 0 albo 1, i ich kolor.
uniform float puffy = 0.0;
uniform vec3 cloud = vec3(0.8);
// Jasny pas nisko nad horyzontem, za górami (kolor i siła); mocniejszy od strony tarczy.
uniform vec3 horizon = vec3(1.0);
uniform float horizon_power = 0.0;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

float star_rand(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float n(vec2 p) {
	return textureLod(noise_tex, p, 0.0).r;
}

void sky() {
	float y = max(EYEDIR.y, 0.0);
	float s = max(dot(EYEDIR, dir), 0.0);
	float halo = pow(s, sheen);
	vec3 col = mix(mid, top, smoothstep(0.0, 0.75, y));
	col = mix(col, glow, clamp(halo * 0.85 + pow(1.0 - y, 9.0) * 0.35 * (0.3 + s), 0.0, 1.0));
	if (horizon_power > 0.0) {
		float low = (1.0 - smoothstep(0.1, 0.52, y)) * (0.3 + 0.9 * smoothstep(-0.1, 0.95, s));
		col = mix(col, horizon, clamp(low * horizon_power, 0.0, 1.0));
	}
	if (aura > 0.0) {
		float r = sqrt(max(2.0 - 2.0 * disc_cos, 0.0));
		col += glow * aura * exp(-max(length(EYEDIR - dir) - r, 0.0) * 7.0);
	}
	if (!AT_CUBEMAP_PASS && stars > 0.0) {
		vec2 st = EYEDIR.xz / (y + 0.35) * 60.0;
		float star = step(star_cut, star_rand(floor(st) + 200.0)) * smoothstep(0.35, 0.05, length(fract(st) - 0.5)) * smoothstep(0.05, 0.3, y);
		col += mix(vec3(1.0), glow * 4.0, 0.4) * star * stars * 0.9;
	}
	float d = smoothstep(disc_cos - 0.0005, disc_cos + 0.0002, s);
	if (AT_CUBEMAP_PASS) {
		col = mix(col, disc * 1.3, d);
	} else {
		vec2 cr = EYEDIR.xy * 1.6;
		col = mix(col, disc * (0.95 + 0.55 * n(cr) + 0.25 * n(cr * 3.1)), d);
		if (puffy > 0.0) {
			vec2 p = EYEDIR.xz / (y + 0.35) * 0.13 + vec2(TIME * 0.0006, 0.13);
			p += (vec2(n(p * 0.9 + 0.31), n(p * 0.9 + 0.67)) - 0.5) * 0.05;
			float k = n(p) * 0.62 + n(p * 2.6 + 0.4) * 0.28 + n(p * 6.3 + 0.7) * 0.1;
			// Strona od tarczy jest jasna, przeciwna w kolorze nieba.
			vec2 to_disc = normalize(dir.xz + vec2(1e-4)) * 0.012;
			float lit = clamp(0.55 + (k - n(p + to_disc) * 0.62 - n((p + to_disc) * 2.6 + 0.4) * 0.28 - 0.05) * 5.0, 0.0, 1.0);
			float body = smoothstep(0.52, 0.58, k) * smoothstep(0.02, 0.1, y) * puffy;
			body *= 1.0 - 0.7 * smoothstep(disc_cos - 0.006, disc_cos, s);
			col = mix(col, mix(mix(cloud, mid, 0.45), mix(cloud, glow, 0.08 + 0.4 * halo) * 1.12, lit), body * 0.9);
		} else {
			vec2 uv = EYEDIR.xz / (y + 0.22) * 0.06;
			uv += (vec2(n(uv * 0.8 + 0.31), n(uv * 0.8 + 0.67)) - 0.5) * 0.12;
			vec2 q = uv * vec2(1.0, 1.7) + vec2(TIME * 0.0005, 0.2);
			float c = n(q) * 0.6 + n(q * 2.3 + 0.4) * 0.28 + n(q * 5.1 + 0.7) * 0.12;
			float m = smoothstep(0.5, 0.64, c) * smoothstep(0.03, 0.2, y);
			if (aura > 0.0) {
				m *= 1.0 - 0.85 * smoothstep(disc_cos - 0.012, disc_cos, s);  // tarcza zostaje czysta
			}
			float rim = m * (1.0 - smoothstep(0.57, 0.68, c));
			col = mix(col, mix(top, mid, 0.45), m * 0.8);
			col += glow * rim * halo * 0.6;
		}
	}
	COLOR = col;
}

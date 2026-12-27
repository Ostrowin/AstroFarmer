// Nowa ziemia Grzybowego Lasu (krok 3): fiolet z łatami morskiego mchu, skała w szerokich pasach i nitki grzybni,
// które wychodzą promieniście z serc. Zastępuje forest_floor w nowym
// wyglądzie lasu (ForestTerrain). COLOR.r = wnętrze jaskini. Te same parametry co forest_floor.gdshader.
shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;

#include "res://art/materials/common.gdshaderinc"
#include "res://art/materials/look.gdshaderinc"
#include "res://art/materials/mycelium.gdshaderinc"

uniform sampler2D heart_tex : filter_linear_mipmap, repeat_disable;  // tools/forest_models/bake_heart.gd
uniform vec3 c_violet : source_color = vec3(0.37, 0.25, 0.55);
uniform vec3 c_deep : source_color = vec3(0.23, 0.155, 0.39);
uniform vec3 c_moss : source_color = vec3(0.14, 0.44, 0.36);
uniform vec3 c_rock : source_color = vec3(0.52, 0.44, 0.68);
uniform vec3 c_rock_dark : source_color = vec3(0.17, 0.125, 0.33);
// Światło odbite w cieniu, tylko na ziemi i skale; zielonkawe, bo fiolet krainy zabiera zieleń mchu.
uniform vec3 shade_fill = vec3(0.3, 0.4, 0.3);
uniform vec3 c_mycelium : source_color = vec3(0.54, 0.94, 0.92);
uniform vec3 c_step : source_color = vec3(1.0, 0.07, 0.05);
uniform vec3 c_step_hot : source_color = vec3(1.0, 0.32, 0.12);
uniform vec3 c_glade : source_color = vec3(0.62, 0.47, 0.22);   // stare złoto Polany
uniform vec3 c_rot : source_color = vec3(0.24, 0.17, 0.12);
// Serca grzybni (x, z, zasięg, faza): 0 = arena, 1 = Grota. Arena, Polana (x, z, promień, wysokość), jaskinie.
uniform vec4 hearts[16];
uniform int heart_count = 0;
uniform vec4 arena = vec4(0.0);
uniform vec4 glade = vec4(0.0);
uniform float glade_rot = 1.0;

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// Grzybnia areny: droga do bossa, zasada tego lasu. Od świata (m, względem areny) do koła tekstury: nitki wiją się łagodnie,
// a promień jest ściśnięty, żeby rozwidlały się już blisko areny i było ich tam gęsto.
vec2 arena_way(vec2 p, float reach) {
	p += (vec2(sin(p.y * 0.18 + 1.0), sin(p.x * 0.17 + 2.0)) * 2.9 + vec2(sin(p.y * 0.47 + p.x * 0.1), sin(p.x * 0.45 - p.y * 0.12)) * 0.8)
		* smoothstep(2.0, 12.0, length(p));
	float r = max(length(p), 0.5);
	// Esy: skręt na przemian w lewo i w prawo, w każdą stronę świata w innym miejscu. Średni kierunek zostaje do areny.
	float side = atan(p.y, p.x);
	float a = 0.21 * sin(7.0 * log(r) + 1.6 * sin(side * 2.0) + 1.1 * sin(side * 3.0 + 1.0));
	p = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * p;
	return p / r * pow(r / reach, 0.5);
}

void fragment() {
	vec2 p = wp.xz;
	vec2 dx = dFdx(p);
	vec2 dy = dFdy(p);
	// Jeden odczyt na duże łaty: R miękka chmura, G i B lekko rwą brzeg.
	vec3 t = texture(look_paint_tex, p / 95.0).rgb;
	vec3 u = texture(look_paint_tex, p.yx / 34.0 + 0.37).rgb;
	float moss = smoothstep(0.545, 0.58, t.r * 0.84 + u.r * 0.1 + u.b * 0.06) * (1.0 - COLOR.r);  // w jaskini nie rośnie
	vec3 col = mix(c_deep, c_violet, smoothstep(0.32, 0.66, u.r));
	col = mix(col, c_moss, moss * 0.92);

	// Skała na stromych zboczach: szerokie pasy warstw, jaśniejsze wierzchy.
	float slope = 1.0 - clamp(wn.y, 0.0, 1.0);
	float rocky = smoothstep(0.3, 0.44, slope + (u.b - 0.5) * 0.12);
	if (rocky > 0.0) {
		float band = texture(look_paint_tex, vec2(wp.y * 0.085 + t.r * 0.35, (p.x + p.y) * 0.006)).r;
		vec3 rock = mix(c_rock_dark, c_rock, smoothstep(0.44, 0.54, band));
		rock = mix(rock, c_moss, smoothstep(0.35, 0.2, slope) * moss);
		col = mix(col, rock, rocky);
	}

	float meadow = 0.0;
	if (glade.z > 0.0) {
		float gd = length(p - glade.xy) + (u.r - 0.5) * 6.0;
		meadow = (1.0 - smoothstep(glade.z * 0.85, glade.z + 3.0, gd)) * (1.0 - rocky);
		float rot_band = smoothstep(glade.z * (1.0 - 0.55 * glade_rot), glade.z, gd) * glade_rot;
		col = mix(col, mix(c_glade * (0.75 + 0.5 * u.r), c_rot, clamp(rot_band * 1.3, 0.0, 1.0)), meadow);
	}

	float dark = COLOR.r;
	col *= mix(1.0, 0.6, dark);
	AO = 1.0 - dark * 0.72;

	// Serce, w którego zasięgu stoimy najgłębiej.
	int best = -1;
	float near = 0.0;
	float next = 0.0;  // drugie serce: na granicy obu zasięgów nitki gasną, zamiast się urywać
	float reach = 1.0;
	for (int i = 0; i < heart_count; i++) {
		float r = i == 0 ? arena.z + 70.0 : (i == 1 ? hearts[i].z : hearts[i].z * 1.45);
		float k = 1.0 - length(p - hearts[i].xy) / r;
		if (k <= near) {
			next = max(next, k);
		} else {
			next = near;
			near = k;
			best = i;
			reach = r;
		}
	}
	float threads = 0.0;
	float pulse = 0.0;
	float show = (1.0 - rocky * 0.9) * (1.0 - meadow);
	if (best != 1) {
		show *= 1.0 - dark;  // w jaskiniach są tylko nitki z serca Groty
	}
	if (best >= 0 && show > 0.0) {
		vec4 h = hearts[best];
		float turn = h.w * 2.4;
		mat2 spin = mat2(vec2(cos(turn), -sin(turn)), vec2(sin(turn), cos(turn))) / reach;
		vec2 q = spin * (p - h.xy);
		vec2 gx = spin * dx;
		vec2 gy = spin * dy;
		if (best == 0) {
			vec2 a = p - h.xy;
			q = arena_way(a, reach);
			gx = arena_way(a + dx, reach) - q;
			gy = arena_way(a + dy, reach) - q;
		}
		vec2 uv = q * 0.5 + 0.5;
		vec4 m;
		if (best == 0 || reach > 25.0) {
			// Wielkie serce: piksel tekstury ma ponad 10 cm i zwykły odczyt łamał nitki. Cztery odczyty dają gładką krzywą.
			vec2 size = vec2(textureSize(heart_tex, 0));
			vec2 at = uv * size - 0.5;
			vec2 f = fract(at);
			at -= f;
			vec2 w0 = (1.0 - f) * (1.0 - f) * (1.0 - f) / 6.0;
			vec2 w1 = (4.0 - 6.0 * f * f + 3.0 * f * f * f) / 6.0;
			vec2 w3 = f * f * f / 6.0;
			vec2 w2 = 1.0 - w0 - w1 - w3;
			vec2 g0 = w0 + w1;
			vec2 g1 = w2 + w3;
			vec2 a = (at - 0.5 + w1 / g0) / size;
			vec2 b = (at + 1.5 + w3 / g1) / size;
			vec2 ddx = gx * 0.5;
			vec2 ddy = gy * 0.5;
			m = (textureGrad(heart_tex, a, ddx, ddy) * g0.x + textureGrad(heart_tex, vec2(b.x, a.y), ddx, ddy) * g1.x) * g0.y
				+ (textureGrad(heart_tex, vec2(a.x, b.y), ddx, ddy) * g0.x + textureGrad(heart_tex, b, ddx, ddy) * g1.x) * g1.y;
		} else {
			m = textureGrad(heart_tex, uv, gx * 0.5, gy * 0.5);
		}
		float from = length(p - h.xy);
		// Włosowate nitki; do areny grubieją od 70 m jak w dawnej ziemi, przy samej arenie są sznurami.
		float cord = best == 0 ? pow(1.0 - smoothstep(arena.z, arena.z + 70.0, from), 2.0) : 0.0;
		float fw = max(abs(dot(m.gb, gx)) + abs(dot(m.gb, gy)), 1e-5);
		vec2 px = abs(dx) + abs(dy);
		float w = (mix(0.026, 0.006, smoothstep(0.05, 0.85, from / reach)) + cord * 0.055) / (max(px.x, px.y) + 1e-5);
		float w_px = max(0.4, w);
		float dist = length(CAMERA_POSITION_WORLD - wp);
		threads = (1.0 - smoothstep(w_px * 0.5, w_px * 0.5 + 0.8, abs(m.r) / fw)) * clamp(w / 0.4, 0.3, 1.0) * (best == 0 ? max(m.a, 1.0 - smoothstep(0.55, 0.95, from / reach)) : m.a) * show * smoothstep(0.0, 0.14, near - next)
			* (best == 0 ? mix(0.4, 1.0, smoothstep(0.0, 0.45, cord)) : 1.0)  // z daleka droga do bossa jest tak słaba jak dawniej
			* mix(1.0 - smoothstep(24.0, 60.0, dist), 1.0 - smoothstep(40.0, 110.0, dist), cord);
		float front = mod(TIME * 3.5 + h.w * 1.7, reach + 8.0);
		pulse = exp(-pow(from - front, 2.0) * 0.6) * near;
	}

	// Odciski stóp: podrażniona grzybnia mieni się na czerwono, jak dotąd.
	vec3 step_glow = vec3(0.0);
	vec2 tm = trail_map(p) * (1.0 - rocky);
	if (tm.y > 0.002) {
		float fine = max(myc_layer(p, 0.16, 0.4, 0.007), myc_layer(p + 3.1, 0.09, 1.9, 0.004) * 0.8);
		float tendril = myc_layer(p + 1.7, 0.3, 1.1, 0.005);
		float red = max(fine * smoothstep(0.1, 0.7, tm.x), tendril * smoothstep(0.35, 0.9, tm.y) * 0.7);
		float wave = noise(p * 7.0 + vec2(TIME * 0.9, -TIME * 0.6));
		float shimmer = 0.35 + 1.5 * smoothstep(0.35, 0.8, wave);
		step_glow = mix(c_step, c_step_hot, smoothstep(0.5, 0.85, wave)) * (red * shimmer * 1.7 + tm.x * 0.05);
		col *= 1.0 - 0.45 * tm.x;
		threads *= 1.0 - smoothstep(0.1, 0.6, tm.x);
	}

	ALBEDO = mix(col, c_mycelium, threads * 0.45);
	ROUGHNESS = 1.0;
	// Dzień: jasne nitki i fale z serc. Noc: własne światło słabe, nitki zapala fala od kroków farmera.
	float lit = mix(0.22 + 0.9 * pulse, 0.07 + 0.25 * pulse, wave_color.a);
	float ring = look_ring(wp);
	// Wspólna fala rysuje też plamy na ziemi (0,28); tu połowa z nich znika, a najjaśniejsze są nitki.
	EMISSION = c_mycelium * threads * lit + wave_color.rgb * ring * (threads * 9.0 - 0.14) + step_glow;
	LOOK_FRAGMENT_LITE(9.0, 0.5, 0.45, 0.0)
	EMISSION += ALBEDO * shade_fill * mix(1.0, 0.3, clamp(wave_color.a * 1.5, 0.0, 1.0)) * (1.0 - dark * 0.6);
}

void light() {
	LOOK_LIGHT(0.0)
}

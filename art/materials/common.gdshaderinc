// Wspólne dla shaderów gry. Dołączać zaraz po shader_type / render_mode:
//   #include "res://art/materials/common.gdshaderinc"
//
// Parametry globalne (Ustawienia projektu → Shader Globals). Ustawia je skrypt ShaderGlobals raz dla wszystkich
// materiałów naraz, więc żaden materiał nie trzyma własnej kopii i nowy shader dostaje je bez dopisywania kodu.
global uniform float night;          // 0 = dzień, 1 = noc (DayNight.apply)
global uniform vec2 wind_dir;        // kierunek wiatru na płaszczyźnie XZ, długość 1 (teren Szczytów; domyślnie +X)
global uniform float wind_strength;  // mnożnik ruchu od wiatru: 1 = zwykły, 0 = bezruch (laboratorium)
global uniform vec3 player_pos;      // stopy gracza w świecie (odginanie roślin); bez gracza daleko pod ziemią
global uniform sampler2D trail_tex;  // odciski stóp (TrailMap): R = odcisk, G = miękka plama wokół; gasną w ok. 10 s
global uniform vec4 trail_rect;      // okno odcisków wokół gracza: x0, z0 świata, bok w metrach (0 = brak)

// Hasz i szum wartości (0..1) z sin(). Te same funkcje były wcześniej skopiowane w 10 shaderach, więc wygląd
// się nie zmienia. Inne warianty (gradientowy szum grzybni, hasz bez sin() w peaks_floor) zostają u siebie.
float hash1(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float hash3(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float noise3(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// Odciski stóp w punkcie świata: x = sam odcisk (krzywy owal, dno 1), y = szeroka miękka plama wokół stopy; oba razy
// świeżość (gasną w TrailMap.FADE_SECONDS). Przy brzegu okna łagodnie znikają. Działa też w vertex() (textureLod).
vec2 trail_map(vec2 xz) {
	if (trail_rect.z <= 0.0) {
		return vec2(0.0);
	}
	vec2 uv = (xz - trail_rect.xy) / trail_rect.z;
	vec2 d = abs(uv - 0.5) * 2.0;
	float m = max(d.x, d.y);
	if (m >= 1.0) {
		return vec2(0.0);
	}
	return textureLod(trail_tex, uv, 0.0).rg * (1.0 - smoothstep(0.8, 0.98, m));
}

float trail(vec2 xz) { return trail_map(xz).x; }
float trail_soft(vec2 xz) { return trail_map(xz).y; }

// Odepchnięcie od gracza: kierunek w świecie (xz, długość 1) razy siła 0..1 w promieniu `radius` (pełna przy stopach);
// rośliny wyżej lub niżej niż ok. 2 m od stóp gracza nie reagują.
vec3 player_push(vec3 world, float radius) {
	vec2 d = world.xz - player_pos.xz;
	float dist = length(d);
	float k = (1.0 - smoothstep(radius * 0.25, radius, dist)) * (1.0 - smoothstep(1.5, 2.5, abs(world.y - player_pos.y - 0.5)));
	return vec3(d.x, 0.0, d.y) / max(dist, 0.05) * k;
}

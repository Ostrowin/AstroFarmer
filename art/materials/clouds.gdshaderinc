// Chmury: wspólny kształt dla nieba (shader w DayNight) i cieni na ziemi (cloud_shadow.gdshader), więc plama cienia
// leży tam, gdzie rzuca ją chmura widoczna na niebie. Parametry ustawia Clouds (scripts/fx/clouds.gd).
// Chmury wiszą na płaskiej wysokości CLOUD_H; jedna kafelka szumu to CLOUD_TILE metrów świata.
const float CLOUD_H = 200.0;
const float CLOUD_TILE = 900.0;

uniform sampler2D cloud_tex : repeat_enable, filter_linear_mipmap;
uniform vec2 cloud_offset = vec2(0.0);   // przesunięcie z wiatrem (w kafelkach)
uniform vec2 cloud_stretch = vec2(1.0);  // > 1 w osi = węższe wstęgi
uniform float cloud_cut = 0.5;           // próg: niżej = więcej chmur

// Miejsce na warstwie chmur, które z punktu `from` widać w kierunku `dir`.
vec2 cloud_uv(vec3 from, vec3 dir) {
	return ((from.xz + dir.xz / dir.y * (CLOUD_H - from.y)) / CLOUD_TILE) * cloud_stretch + cloud_offset;
}

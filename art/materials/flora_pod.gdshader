shader_type spatial;
// Lampiony obcych drzew (AlienTree): bańka na łodyżce kołysze się jak wahadło, każda we własnym rytmie,
// a do tego razem z całym drzewem (ten sam wiatr co w korze i liściach, liczony na wysokości zawieszenia).
// COLOR.rgb = kolor (liniowy), COLOR.a = faza 0..1. UV2.x = ile metrów pod punktem zawieszenia,
// UV2.y = 1 bańka, 0 łodyżka. UV.x dookoła bańki, UV.y od góry do dołu.

#include "res://art/materials/common.gdshaderinc"
uniform float tree_height = 6.0;

varying float vbulb;

void vertex() {
	float wind_phase = dot(NODE_POSITION_WORLD.xz, vec2(0.37, 0.21));
	float h = clamp((VERTEX.y + UV2.x) / tree_height, 0.0, 1.3);
	float s = h * h;
	VERTEX.x += sin(TIME * 0.9 + wind_phase) * 0.12 * s * wind_strength;
	VERTEX.z += cos(TIME * 0.7 + wind_phase * 1.3) * 0.08 * s * wind_strength;
	// wahadło: wychylenie (rad) razy odległość od punktu zawieszenia; przy wychyleniu bańka lekko się unosi
	float ph = COLOR.a * 6.2831;
	float ax = sin(TIME * (1.2 + COLOR.a * 0.5) + ph + wind_phase) * 0.07 + sin(TIME * 2.9 + ph * 3.0) * 0.015;
	float az = cos(TIME * (0.95 + COLOR.a * 0.4) + ph * 1.7 + wind_phase) * 0.05;
	VERTEX.x += ax * UV2.x * wind_strength;
	VERTEX.z += az * UV2.x * wind_strength;
	VERTEX.y += 0.5 * (ax * ax + az * az) * UV2.x * wind_strength;
	vbulb = UV2.y;
}

void fragment() {
	vec3 c = COLOR.rgb;
	// żeberka jak w papierowym lampionie, jaśniejszy środek
	float ribs = 0.82 + 0.18 * cos(UV.x * 6.2831 * 7.0);
	float core = clamp(1.0 - abs(UV.y - 0.55) * 1.6, 0.0, 1.0);
	ALBEDO = mix(c, mix(c, vec3(1.0), 0.3) * ribs, vbulb);
	ROUGHNESS = mix(0.85, 0.35, vbulb);
	RIM = 0.5 * vbulb;
	RIM_TINT = 0.6;
	BACKLIGHT = c * 0.7 * vbulb;
	EMISSION = c * vbulb * ribs * mix(0.6, 4.0, night) * (0.55 + 0.6 * core);
}

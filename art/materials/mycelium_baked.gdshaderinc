// Tańsza grzybnia: ten sam wzór co mycelium.gdshaderinc, ale zawirowany szum jest zapisany raz w teksturze
// (tools/forest_models/bake_mycelium.gd). Jeden odczyt na warstwę zamiast trzech szumów, a gdzie nitek nie ma, żadnego.
// Tekstura ma połówkową dokładność (16 bitów): 8-bitowa zamieniała nitki w szerokie pasy.
// R = wartość (nitka tam, gdzie 0), GB = jej nachylenie na komórkę szumu, więc grubość liczy się bez fwidth()
// i warstwę wolno pominąć w warunku. Włącza ją scripts/fx/forest_mycelium.gd.

#define MYCELIUM_BAKED
#include "res://art/materials/mycelium.gdshaderinc"

uniform sampler2D mycelium_tex : repeat_enable, filter_linear_mipmap;
const float MYC_PERIOD = 12.0;  // komórek szumu na bok tekstury, jak PERIOD w bake_mycelium.gd

float myc_baked_layer(vec2 p, vec2 dx, vec2 dy, float m_per_px, float meters, float rot, float width_m) {
	float c = cos(rot);
	float s = sin(rot);
	mat2 to_cell = mat2(vec2(c, -s), vec2(s, c));
	vec2 gx = to_cell * dx / meters;
	vec2 gy = to_cell * dy / meters;
	vec3 t = textureGrad(mycelium_tex, to_cell * p / (meters * MYC_PERIOD), gx / MYC_PERIOD, gy / MYC_PERIOD).rgb;
	float fw = max(abs(dot(t.gb, gx)) + abs(dot(t.gb, gy)), 1e-4);
	float w = width_m / m_per_px;
	float w_px = max(0.35, w);
	float faint = clamp(w / 0.35, 0.35, 1.0);
	return (1.0 - smoothstep(w_px * 0.5, w_px * 0.5 + 0.8, abs(t.r) / fw)) * faint;
}

// need: ile z tych nitek zobaczymy (maska razy zanikanie); przy zerze nic nie liczymy.
float mycelium_threads_masked(vec2 p, float cord, float need) {
	vec2 dx = dFdx(p);
	vec2 dy = dFdy(p);
	if (need <= 0.002) {
		return 0.0;
	}
	vec2 px = abs(dx) + abs(dy);
	float m_per_px = max(px.x, px.y) + 1e-5;
	float t = myc_baked_layer(p, dx, dy, m_per_px, 2.6, 0.0, 0.0015 + cord * 0.09);
	t = max(t, myc_baked_layer(p, dx, dy, m_per_px, 1.3, 1.3, 0.001 + cord * 0.035) * 0.65);
	t = max(t, myc_baked_layer(p + 7.0, dx, dy, m_per_px, 0.7, 2.4, 0.0008) * 0.3 * (1.0 - cord));
	return t;
}

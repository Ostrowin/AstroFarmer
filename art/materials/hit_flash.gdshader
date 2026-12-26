// Nakładka (material_overlay) na trafione stworzenie (HitFx): jasna krawędź i lekkie rozjaśnienie, dodawane do koloru,
// więc rysunek i barwy stworzenia zostają widoczne. `ripe` = osłabiony, gotowy do „zbioru”: ciepła pulsująca krawędź.
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

instance uniform float hit = 0.0;
instance uniform float ripe = 0.0;
// Zapowiedź ataku 0..1: czerwony żar rośnie, tuż przed ciosem jasny błysk.
instance uniform float tell = 0.0;
uniform vec3 color : source_color = vec3(1.0, 0.95, 0.85);
// Ostatnia chwila przed ciosem: kolor liniowy oraz siła na całym ciele (x) i na krawędzi (y). Ustawia HitFx.set_new_look.
uniform vec3 strike_color = vec3(1.0, 0.8, 0.6);
uniform vec2 strike_power = vec2(0.25, 0.8);
uniform vec3 tell_color : source_color = vec3(1.0, 0.16, 0.1);
uniform vec3 ripe_color : source_color = vec3(1.0, 0.72, 0.2);

void vertex() {
	// Odrobinę nad powierzchnią, żeby nie migotało na modelach z własnym ruchem w shaderze.
	VERTEX += NORMAL * 0.004;
}

void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.8);
	float pulse = 0.6 + 0.4 * sin(TIME * 7.0);
	ALBEDO = color * hit * (0.22 + 1.5 * fres) + ripe_color * ripe * pulse * (0.06 + 1.2 * fres)
		+ tell_color * tell * (0.18 + 1.6 * fres) + strike_color * smoothstep(0.82, 0.95, tell) * (strike_power.x + strike_power.y * fres);
}

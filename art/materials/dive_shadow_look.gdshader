// Cień nurkującego Bonepickera w nowym wyglądzie: ciemny środek i miękki, malowany obrys w kolorze akcentu krainy.
// W dzień obrys jest słaby (odróżnia cień ptaka od cieni żeber), nocą mocny, bo samego cienia na czarnej ziemi nie widać.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://art/materials/common.gdshaderinc"
#include "res://art/materials/look.gdshaderinc"

uniform sampler2D silhouette : filter_linear_mipmap, repeat_disable;
uniform vec3 accent : source_color = vec3(1.0, 0.12, 0.62);
uniform float strength = 0.0;  // 0..1, rośnie przed uderzeniem

void fragment() {
	vec3 paint = texture(look_paint_tex, UV * 1.7).rgb;
	// margines na miękki obrys, żeby nie ucinała go krawędź siatki
	vec2 uv = (UV - 0.5) * 1.14 + 0.5 + (paint.rb - 0.5) * 0.014;
	float inside = smoothstep(0.25, 0.8, textureLod(silhouette, uv, 1.5).a);
	float around = smoothstep(0.02, 0.45, textureLod(silhouette, uv, 4.0).a);
	float edge = around * (1.0 - inside) * (0.55 + 0.7 * paint.r);
	float night_k = smoothstep(0.8, 1.0, night);
	edge = clamp(edge * mix(0.75, 1.0, night_k), 0.0, 1.0);
	ALBEDO = mix(vec3(0.0015, 0.0008, 0.0018), accent * mix(0.75, 1.5, night_k), edge);
	ALPHA = max(inside * clamp(pow(strength, 0.7) * 1.05, 0.0, 1.0), edge * (0.75 + 0.25 * strength));
}

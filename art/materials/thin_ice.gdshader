shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque;
// Cienki lód nad szczeliną lodowca (ThinIce, etap 2 Szczytów): ciemniejszy od śniegu i lodowca, widać pod nim głębię,
// po wierzchu jasne pęknięcia. `crack` 0..1: pęknięcia rosną od środka i lód bieleje (trzeszczy pod stopami).
#include "res://art/materials/common.gdshaderinc"

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float crack = 0.0;
uniform vec2 size = vec2(7.0, 3.0);

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = (UV - 0.5) * size;
	float n = texture(noise_tex, wp.xz * 0.12).r;
	float n2 = texture(noise_tex, wp.xz * 0.45 + 0.3).r;
	vec3 deep = vec3(0.05, 0.16, 0.3);
	vec3 top = vec3(0.24, 0.42, 0.62);
	vec3 col = mix(deep, top, 0.35 + 0.5 * n);
	// Stałe pęknięcia (zawsze widać, że lód jest cienki) i nowe, rosnące od środka.
	float lines = smoothstep(0.47, 0.5, n2) * (1.0 - smoothstep(0.5, 0.53, n2));
	float lines2 = smoothstep(0.48, 0.5, n) * (1.0 - smoothstep(0.5, 0.52, n));
	float grow = 1.0 - smoothstep(crack * 4.5, crack * 4.5 + 0.6, length(p * vec2(0.6, 1.0)));
	col = mix(col, vec3(0.82, 0.9, 1.0), lines * 0.55 + lines2 * grow * 0.9);
	col = mix(col, vec3(0.75, 0.82, 0.92), crack * 0.35);
	// Brzeg wtapia się w lodowiec.
	float edge = smoothstep(0.0, 0.6, min(size.x * 0.5 - abs(p.x), size.y * 0.5 - abs(p.y)));
	ALBEDO = col;
	ROUGHNESS = 0.08 + crack * 0.3;
	SPECULAR = 0.8;
	EMISSION = vec3(0.1, 0.35, 0.6) * night * 0.25 * (lines + lines2 * grow);
	ALPHA = mix(0.75, 0.97, edge) ;
}

// Tęczowy kożuch na wodzie (Bagna Mgieł, Głębiny): cienka warstwa żelazistego oleju nad złożem Bog Iron.
// Smugi z szumu (powoli wirują), kolor tęczy zależny od grubości smugi i kąta patrzenia (jak prawdziwy film),
// postrzępiony brzeg; nocą lekko się tli (`night`), żeby dało się go znaleźć.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float strength = 1.0;   // 1 = pełny kożuch, 0 = wybrany (znika)
#include "res://art/materials/common.gdshaderinc"
uniform float seed = 0.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 rainbow(float t) {
	return 0.5 + 0.5 * cos(6.2831 * (t + vec3(0.0, 0.33, 0.67)));
}

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float r = length(uv);
	vec2 wp = world_pos.xz * 0.07 + vec2(seed, seed * 0.7);
	float swirl = texture(noise_tex, wp + vec2(TIME * 0.006, -TIME * 0.004)).r;
	float swirl2 = texture(noise_tex, wp * 2.3 - vec2(TIME * 0.01, TIME * 0.007)).r;
	// postrzępiony brzeg plamy
	float edge = 1.0 - smoothstep(0.3 + 0.6 * swirl2, 0.98, r);
	// smugi: grubość filmu z szumu, kilka pasm
	float thick = swirl * 2.2 + swirl2 * 0.6;
	float bands = fract(thick);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	vec3 col = rainbow(thick * 2.0 + swirl2 * 1.5 + fres * 0.4);
	col = mix(vec3(0.35, 0.18, 0.05), col, 0.75);   // rdzawe tło żelaza
	float streak = smoothstep(0.35, 0.5, bands) * (1.0 - smoothstep(0.55, 0.75, bands));  // cienkie smugi
	ALBEDO = mix(vec3(0.03, 0.035, 0.03), col, streak);
	ROUGHNESS = 0.06;
	METALLIC = 0.35;
	SPECULAR = 0.8;
	EMISSION = col * (0.04 + 0.25 * night) * streak;
	ALPHA = edge * (0.12 + 0.6 * streak) * strength;
}

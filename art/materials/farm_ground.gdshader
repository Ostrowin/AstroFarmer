// Ziemia farmy w nowym wyglądzie: mięta w dużych plamach farby i jasna ścieżka z ostrym, postrzępionym brzegiem.
// Mapy ścieżek i łat maluje FarmLook. Stary wygląd ma dalej ground.gdshader.
shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://art/materials/common.gdshaderinc"
#include "res://art/materials/look.gdshaderinc"

uniform sampler2D path_map : repeat_disable, filter_linear_mipmap_anisotropic;  // 0.5 = brzeg ścieżki
uniform sampler2D patch_map : repeat_disable, filter_linear_mipmap;  // R fiolet, G odcień
uniform vec4 path_rect;   // róg i bok mapy ścieżek w metrach
uniform float patch_size;  // bok mapy łat w metrach
uniform vec3 c_mint : source_color = vec3(0.31, 0.75, 0.57);
uniform vec3 c_light : source_color = vec3(0.42, 0.84, 0.66);
uniform vec3 c_deep : source_color = vec3(0.2, 0.62, 0.5);
uniform vec3 c_violet : source_color = vec3(0.56, 0.5, 0.78);
uniform vec3 c_path : source_color = vec3(0.74, 0.6, 0.67);
uniform vec3 c_path_light : source_color = vec3(0.77, 0.66, 0.71);
uniform vec3 c_path_edge : source_color = vec3(0.58, 0.45, 0.58);
uniform float night_tips = 0.0;  // nocny blask ziemi pod świecącą trawą
uniform vec3 night_tips_color : source_color = vec3(0.2, 0.95, 0.82);

varying vec3 wp;

// Dwie, trzy wielkie miękkie plamy w kadrze, które prawie stoją w miejscu. Ten sam wzór w farm_grass i farm_ground.
float glow_patch(vec2 p) {
	return smoothstep(0.3, 0.85, sin(p.x * 0.13 + 0.4 + TIME * 0.02) * sin(p.y * 0.115 + 1.34 - TIME * 0.015));
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 m = texture(patch_map, wp.xz / patch_size + 0.5).rgb;
	vec3 a = texture(look_paint_tex, wp.xz / 15.0).rgb;
	vec3 b = texture(look_paint_tex, wp.zx / 4.3 + 0.37).rgb;
	float k = a.r * 0.6 + b.r * 0.28 + b.b * 0.12 + (m.g - 0.5) * 0.35;
	vec3 col = mix(c_mint, c_deep, 1.0 - smoothstep(0.42, 0.455, k));
	col = mix(col, c_light, smoothstep(0.55, 0.585, k));
	col = mix(col, c_violet, m.r * 0.22);
	vec2 uv = (wp.xz - path_rect.xy) / path_rect.zw;
	if (max(abs(uv.x - 0.5), abs(uv.y - 0.5)) < 0.5) {
		float d = texture(path_map, uv).r + (a.r - 0.5) * 0.09 + (b.r - 0.5) * 0.11 + (texture(look_paint_tex, wp.xz / 1.7).b - 0.5) * 0.05;
		vec3 pc = mix(c_path, c_path_edge, 1.0 - smoothstep(0.40, 0.44, k - (d - 0.55) * 0.25));
		pc = mix(pc, c_path_light, smoothstep(0.54, 0.57, k));
		pc = mix(c_path_edge, pc, smoothstep(0.512, 0.525, d));
		col = mix(col, pc, smoothstep(0.494, 0.503, d));
	}
	ALBEDO = col;
	ROUGHNESS = 1.0;
	if (night_tips > 0.0) {
		EMISSION = night_tips_color * night_tips * night * glow_patch(wp.xz) * (0.25 + 0.75 * smoothstep(0.46, 0.6, k));
	}
	LOOK_FRAGMENT_LITE(9.0, 0.3, 1.0, 0.0)
}

void light() {
	LOOK_LIGHT(0.0)
}

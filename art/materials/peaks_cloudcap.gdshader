// Czapa śnieżycy nad szczytem widziana z daleka (dalej niż sięga mgła wolumetryczna): spłaszczona kula,
// półprzezroczysta, gęstsza w środku (patrząc prosto), z poszarpanym brzegiem z szumu, który płynie z wiatrem.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded, shadows_disabled;

uniform vec3 color : source_color = vec3(0.92, 0.95, 1.0);
uniform vec3 shade : source_color = vec3(0.7, 0.76, 0.86);
uniform float opacity = 0.85;
#include "res://art/materials/common.gdshaderinc"
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

varying vec3 wp;
varying vec3 lp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lp = VERTEX;
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec2 flow = wind_dir * TIME * 0.012;
	float n = texture(noise_tex, wp.xz * 0.006 - flow).r * 0.6 + texture(noise_tex, wp.xy * 0.011 + flow * 1.7).r * 0.4;
	float a = smoothstep(0.15, 0.75, facing + (n - 0.5) * 0.9);
	a *= smoothstep(-0.6, -0.2, lp.y);           // spód rozmyty (osiada na zboczach)
	ALBEDO = mix(shade, color, clamp(lp.y * 0.5 + 0.6 + n * 0.3, 0.0, 1.0));
	ALPHA = a * opacity;
}

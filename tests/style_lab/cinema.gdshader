shader_type canvas_item;
// Styl A "Kinowa atmosfera" (warstwa 2D): gradacja kolorów (turkusowe cienie, ciepłe światła),
// delikatna aberracja na brzegach, winieta i ziarno filmu. Resztę robi środowisko 3D
// (mgła wolumetryczna, AO, SSIL, bloom, głębia ostrości) ustawiane w tests/_style_shots.gd.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec3 shadow_tone : source_color = vec3(0.16, 0.36, 0.42);
uniform vec3 light_tone : source_color = vec3(1.0, 0.9, 0.78);
uniform float grade = 0.5;
uniform float vignette = 0.45;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 d = SCREEN_UV - 0.5;
	vec2 ca = d * 0.0025;
	vec3 c = vec3(textureLod(screen_tex, SCREEN_UV + ca, 0.0).r, textureLod(screen_tex, SCREEN_UV, 0.0).g, textureLod(screen_tex, SCREEN_UV - ca, 0.0).b);
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 tone = mix(shadow_tone, light_tone, smoothstep(0.05, 0.75, l));
	c = mix(c, c * tone * 1.6, grade * 0.45);
	c = mix(c, smoothstep(0.0, 1.0, c), 0.35);
	c *= 1.0 - dot(d, d) * vignette * 1.6;
	c += (hash(FRAGCOORD.xy + fract(TIME) * 91.0) - 0.5) * 0.035;
	COLOR = vec4(c, 1.0);
}

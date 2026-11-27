shader_type canvas_item;
// Styl C "Pikselowe lo-fi": duże piksele (jak render w ~400x225), ograniczona paleta
// z ditheringiem Bayera, mocniejszy kontrast i nasycenie.

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float pix = 4.0;
uniform float levels = 10.0;
uniform float saturation = 1.25;
uniform float contrast = 1.12;
uniform float night_lift = 0.0;

float bayer4(vec2 p) {
	int x = int(mod(p.x, 4.0)), y = int(mod(p.y, 4.0));
	int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[y * 4 + x]) + 0.5) / 16.0;
}

void fragment() {
	vec2 cell = floor(FRAGCOORD.xy / pix);
	vec2 uv = (cell * pix + pix * 0.5) * SCREEN_PIXEL_SIZE;
	vec3 c = textureLod(screen_tex, uv, 0.0).rgb + night_lift;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, saturation);
	c = (c - 0.5) * contrast + 0.5;
	c = clamp(c, 0.0, 1.0);
	float th = (bayer4(cell) - 0.5) * 0.6;
	c = floor(c * (levels - 1.0) + 0.5 + th) / (levels - 1.0);
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}

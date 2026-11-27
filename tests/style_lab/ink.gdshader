shader_type canvas_item;
// Styl B "Komiks tuszem" (Moebius / Sable): płaskie plamy koloru w 4 tonach, pastelowa paleta
// na papierze, cienkie linie z różnic jasności, kreskowanie w cieniach (krzyżowe w najciemniejszych).

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec3 paper : source_color = vec3(0.96, 0.92, 0.82);
uniform vec3 ink : source_color = vec3(0.09, 0.07, 0.12);
uniform float pastel = 0.15;
uniform float hatch_dark = 0.22;
uniform float edge_k = 0.24;
uniform float night_lift = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float luma(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec3 c = textureLod(screen_tex, SCREEN_UV, 0.0).rgb + night_lift;
	float l = luma(c);
	// płaskie tony: zachowaj barwę, skwantuj jasność
	vec3 chroma = c / max(l, 0.001);
	float band = l < 0.1 ? 0.22 : (l < 0.3 ? 0.48 : (l < 0.6 ? 0.78 : 1.0));
	vec3 col = clamp(chroma * band, 0.0, 1.0);
	col = mix(col, vec3(luma(col)), pastel);
	col = mix(col, col * paper, 0.35);
	col = mix(col, paper, 0.04 + 0.06 * smoothstep(0.7, 1.0, band));
	// linie z gradientu jasności (Sobel)
	float tl = luma(textureLod(screen_tex, SCREEN_UV + px * vec2(-1, -1), 0.0).rgb), t = luma(textureLod(screen_tex, SCREEN_UV + px * vec2(0, -1), 0.0).rgb), tr = luma(textureLod(screen_tex, SCREEN_UV + px * vec2(1, -1), 0.0).rgb);
	float ml = luma(textureLod(screen_tex, SCREEN_UV + px * vec2(-1, 0), 0.0).rgb), mr = luma(textureLod(screen_tex, SCREEN_UV + px * vec2(1, 0), 0.0).rgb);
	float bl = luma(textureLod(screen_tex, SCREEN_UV + px * vec2(-1, 1), 0.0).rgb), b = luma(textureLod(screen_tex, SCREEN_UV + px * vec2(0, 1), 0.0).rgb), br = luma(textureLod(screen_tex, SCREEN_UV + px * vec2(1, 1), 0.0).rgb);
	float gx = -tl - 2.0 * ml - bl + tr + 2.0 * mr + br, gy = -tl - 2.0 * t - tr + bl + 2.0 * b + br;
	float edge = smoothstep(edge_k, edge_k * 2.5, sqrt(gx * gx + gy * gy) / max(l * 2.0 + 0.1, 0.1));
	// kreskowanie w cieniach
	vec2 f = FRAGCOORD.xy;
	float h1 = 1.0 - smoothstep(0.0, 1.4, abs(mod(f.x + f.y, 7.0) - 3.5) - 1.6);
	float h2 = 1.0 - smoothstep(0.0, 1.4, abs(mod(f.x - f.y, 7.0) - 3.5) - 1.6);
	float dark = 1.0 - smoothstep(hatch_dark * 0.4, hatch_dark, l);
	float darker = 1.0 - smoothstep(hatch_dark * 0.12, hatch_dark * 0.4, l);
	float hatch = max(h1 * dark, h2 * darker) * (0.75 + 0.25 * noise(f * 0.05));
	col = mix(col, ink, clamp(max(edge * 0.85, hatch * 0.55), 0.0, 1.0));
	col *= 0.95 + 0.05 * noise(f * 0.8);
	COLOR = vec4(col, 1.0);
}

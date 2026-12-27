// Proste góry w tle nowego wyglądu: wielkie plamy koloru, które wyrastają z jasnej mgły. Siatka jak w land_flora.gdshader:
// UV.x część, COLOR.r odcień od low do high, COLOR.g mech na półkach, UV2.x nocne świecenie.
// Mgłę liczą same (FOG): u podnóża gęsta, ku szczytom rzadsza. Kolor mgły podaje skrypt co klatkę ze środowiska.
shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, shadows_disabled;
#include "res://art/materials/common.gdshaderinc"
#include "res://art/materials/look.gdshaderinc"

uniform vec4 low[6] : source_color;
uniform vec4 high[6] : source_color;
uniform vec3 fog_color = vec3(0.7, 0.8, 1.0);  // liniowy, z energią
uniform float fog_far = 820.0;    // metry, przy których zostaje ok. 37% góry
uniform float foot = 34.0;        // wysokość gęstej mgły u podnóża
uniform float lift = 0.0;         // dodatkowa jasność w dzień (muszla pod światło)
uniform float spots = 34.0;       // wielkość plam farby w metrach

varying vec3 tone;
varying vec3 moss;
varying vec2 extra;
varying vec3 world;

void vertex() {
	int part = int(UV.x + 0.5);
	tone = mix(low[part].rgb, high[part].rgb, COLOR.r);
	moss = mix(low[5].rgb, high[5].rgb, COLOR.r);
	extra = vec2(COLOR.g, UV2.x);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 t = texture(look_paint_tex, (abs(n.y) > 0.6 ? world.xz : vec2(world.x + world.z, world.y * 1.3)) / (spots * 2.0)).rgb;
	vec3 col = mix(tone, moss, smoothstep(0.4, 0.6, extra.x + (t.r - 0.5) * 0.6));
	col = look_strokes(col, clamp((t.r - 0.5) * 3.0 + 0.5, 0.0, 1.0), t.b, 0.4);
	ALBEDO = col;
	ROUGHNESS = 1.0;
	EMISSION = col * look_ambient(n) + look_edge(n, (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz, col) * 0.7 + tone * extra.y * night * 0.5 + tone * lift * clamp(1.0 - 3.0 * night, 0.0, 1.0) * clamp(1.0 - 1.6 * dot(n, look_dir), 0.0, 1.0);  // tylko strona w cieniu
	float thick = 1.0 - exp(-length(VERTEX) / fog_far);
	thick = mix(thick, 1.0, 0.85 * exp(-max(world.y - 8.0, 0.0) / foot));
	FOG = vec4(fog_color, thick);
}

void light() {
	LOOK_LIGHT(0.0)
}

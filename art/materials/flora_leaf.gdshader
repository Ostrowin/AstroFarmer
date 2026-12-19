shader_type spatial;
// Liście obcych drzew (AlienTree): każdy liść to karta, a jej kształt i żyłki liczy shader z UV
// (bez tekstur, ostre z bliska i z daleka). UV.x w poprzek karty, UV.y od nasady do czubka.
// UV2.x = rodzaj liścia (0 szeroki, 1 pierzasty, 2 wstęga, 3 wachlarz, 4 macki, 5 kryształ), UV2.y = faza.
// Normalne są wygięte na zewnątrz korony (miękkie światło całej korony), z obu stron takie same.
render_mode cull_disabled, depth_draw_opaque;

uniform vec3 color_a : source_color = vec3(0.05, 0.3, 0.35);
uniform vec3 color_b : source_color = vec3(0.3, 0.9, 0.8);
uniform vec3 vein : source_color = vec3(1.0, 0.4, 0.8);
uniform vec3 glow : source_color = vec3(0.3, 1.0, 0.9);
#include "res://art/materials/common.gdshaderinc"
uniform float translucency = 0.5;
uniform float iridescence = 0.0;
uniform float tree_height = 6.0;

varying float vtype;


void vertex() {
	float wind_phase = dot(NODE_POSITION_WORLD.xz, vec2(0.37, 0.21));
	vtype = UV2.x;
	float h = clamp(VERTEX.y / tree_height, 0.0, 1.3);
	float s = h * h;
	VERTEX.x += sin(TIME * 0.9 + wind_phase) * 0.12 * s * wind_strength;
	VERTEX.z += cos(TIME * 0.7 + wind_phase * 1.3) * 0.08 * s * wind_strength;
	VERTEX += NORMAL * sin(TIME * (4.0 + UV2.y * 3.0) + UV2.y * 40.0) * 0.035 * UV.y * wind_strength;
	if (vtype > 1.5 && vtype < 2.5) {
		VERTEX.x += sin(TIME * 1.6 + UV.y * 5.0 + UV2.y * 20.0) * 0.14 * UV.y * wind_strength;
		VERTEX.z += cos(TIME * 1.3 + UV.y * 4.0 + UV2.y * 13.0) * 0.11 * UV.y * wind_strength;
	}
	if (vtype > 3.5 && vtype < 4.5) {
		VERTEX += NORMAL * sin(TIME * 1.8 + UV2.y * 30.0) * 0.08 * UV.y * wind_strength;
	}
	// Krzaki (i najniższe liście drzew) rozchylają się przed graczem; korony wysoko nad nim nie reagują.
	vec3 lw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 push = player_push(lw, 1.3);
	float pk = length(push);
	if (pk > 0.002) {
		VERTEX += inverse(mat3(MODEL_MATRIX)) * ((push * 0.35 - vec3(0.0, 0.06 * pk, 0.0)) * (0.3 + 0.7 * UV.y));
	}
}

// Każda funkcja zwraca: x = maska (1 = liść), y = żyłki / świecące elementy, z = odległość od brzegu (0..1), w = dodatkowo.
vec4 leaf_broad(vec2 uv) {
	float x = abs(uv.x - 0.5) * 2.0, v = uv.y;
	float w = pow(sin(3.14159 * pow(clamp(v, 0.0, 1.0), 0.72)), 0.85) * (1.0 - 0.2 * v);
	w *= 0.9 + 0.1 * sin(v * 38.0);
	float m = step(x, w) * step(0.03, v);
	float stem = step(x, 0.05) * step(v, 0.12);
	float rib = 1.0 - smoothstep(0.025, 0.05, x);
	float sv = abs(fract(v * 8.0 - x * 1.5) - 0.5);
	float side = (1.0 - smoothstep(0.035, 0.08, sv)) * step(0.05, x) * (1.0 - smoothstep(0.6, 1.0, x / max(w, 0.01)));
	float edge = clamp((w - x) / 0.18, 0.0, 1.0);
	return vec4(max(m, stem), max(rib, side * 0.75), edge, 0.0);
}
vec4 leaf_frond(vec2 uv) {
	float x = abs(uv.x - 0.5) * 2.0, v = uv.y;
	float w = pow(sin(3.14159 * clamp(v * 1.03, 0.0, 1.0)), 0.55) * (1.0 - 0.15 * v);
	float rib = 1.0 - smoothstep(0.035, 0.07, x);
	float k = fract(v * 26.0 - x * 2.6);
	float leaflet = step(k, 0.6) * step(x, w * (0.85 + 0.15 * sin(k * 3.14159)));
	float m = max(rib * step(v, 0.985), leaflet);
	float vv = rib + (1.0 - smoothstep(0.0, 0.07, abs(k - 0.3))) * 0.5 * leaflet;
	return vec4(m, vv, clamp((w - x) / 0.25, 0.0, 1.0), k);
}
vec4 leaf_ribbon(vec2 uv) {
	float x = abs(uv.x - 0.5) * 2.0, v = uv.y;
	float w = (0.95 - 0.5 * v) * smoothstep(0.0, 0.05, v) * (1.0 - smoothstep(0.93, 1.0, v) * 0.6);
	float m = step(x, w) * step(v, 0.99);
	float edge = clamp((w - x) / 0.35, 0.0, 1.0);
	float mid = 1.0 - smoothstep(0.06, 0.16, x);
	vec2 q = vec2(x * 0.9, fract(v * 12.0) - 0.5);
	float beads = (1.0 - step(0.2, length(q))) * step(0.15, v) * step(v, 0.85);
	float tip = smoothstep(0.8, 0.97, v);
	return vec4(m, max(max(mid * 0.6, beads), tip * 0.9), edge, beads);
}
vec4 leaf_fan(vec2 uv) {
	vec2 p = vec2((uv.x - 0.5) * 1.5, uv.y);
	float r = length(p), a = atan(p.x, p.y);
	float rim = 0.97 - 0.05 * (0.5 + 0.5 * cos(a * 11.0));
	float m = step(r, rim) * step(abs(a), 0.95) * step(0.06, r);
	m *= 1.0 - step(abs(a), 0.05) * step(0.55, r);
	float stem = step(abs(p.x), 0.025) * step(r, 0.2);
	float rv = abs(fract(a * 7.5) - 0.5);
	float veins = (1.0 - smoothstep(0.03, 0.08, rv)) * step(0.12, r);
	return vec4(max(m, stem), veins, clamp((rim - r) / 0.25, 0.0, 1.0), r);
}
vec4 leaf_tendril(vec2 uv) {
	vec2 p = vec2((uv.x - 0.5) * 1.8, uv.y);
	float m = 0.0, tip = 0.0;
	for (int i = 0; i < 7; i++) {
		float fi = float(i);
		float ang = (fi / 6.0 - 0.5) * 1.5;
		float len = 0.78 + 0.18 * hash1(fi + 1.0);
		float xc = sin(ang) * p.y * 0.85 + sin(p.y * 9.0 + fi * 2.1) * 0.045 * p.y;
		float wd = 0.075 * (1.0 - p.y * 0.65);
		m = max(m, step(abs(p.x - xc), wd) * step(p.y, len));
		vec2 tp = vec2(sin(ang) * len * 0.85 + sin(len * 9.0 + fi * 2.1) * 0.045 * len, len);
		float d = length(p - tp);
		tip = max(tip, step(d, 0.07));
	}
	return vec4(max(m, tip), tip, 1.0 - tip * 0.0, 0.0);
}
vec4 leaf_shard(vec2 uv) {
	float x = (uv.x - 0.5) * 2.0, v = uv.y;
	float w = min(v * 5.0, 1.0) * (1.0 - v);
	float m = step(abs(x), w);
	float edge = clamp((w - abs(x)) / 0.15, 0.0, 1.0);
	return vec4(m, 1.0 - edge, edge, step(0.0, x));
}

void fragment() {
	int t = int(vtype + 0.5);
	vec4 s;
	if (t == 0) s = leaf_broad(UV);
	else if (t == 1) s = leaf_frond(UV);
	else if (t == 2) s = leaf_ribbon(UV);
	else if (t == 3) s = leaf_fan(UV);
	else if (t == 4) s = leaf_tendril(UV);
	else s = leaf_shard(UV);
	vec3 base = mix(color_a, color_b, smoothstep(0.0, 1.0, UV.y)) * COLOR.rgb;
	base *= mix(0.72, 1.0, s.z);
	vec3 col = mix(base, vein, s.y * 0.55);
	if (t == 5) col *= mix(0.7, 1.2, s.w);
	if (iridescence > 0.0) {
		float f = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
		vec3 ir = 0.5 + 0.5 * cos(6.2831 * (f * 1.3 + UV.y * 0.4 + vec3(0.0, 0.33, 0.67)));
		col = mix(col, col * 0.5 + ir * 0.6, iridescence * (0.35 + 0.65 * f));
	}
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = col;
	ALPHA = s.x;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = UV * 256.0;
	ROUGHNESS = 0.55;
	SPECULAR = 0.35;
	BACKLIGHT = col * translucency;
	float g = (t == 2 || t == 4 || t == 5) ? s.y : s.y * 0.5;
	EMISSION = glow * g * night * 2.2 + base * night * 0.06;
}

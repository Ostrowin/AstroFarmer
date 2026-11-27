shader_type spatial;
// Drzewa-grzyby z MushroomGen. Jeden shader, część wybiera `part`:
//   0 trzon (włókna wzdłuż), 1 wierzch kapelusza (plamki), 2 blaszki (promieniste linie, świecą), 3 nitki (świecą).
// Kolory z wierzchołków (paleta z ziarna); świecenie blaszek i nitek ma kolor wierzchołka.
// UV na kapeluszu: x = kąt (0..1), y = odległość od środka (0..1). Normalne zawsze te podane w siatce.
render_mode cull_disabled;

uniform int part = 0;
uniform float night = 0.0;
uniform float wind = 1.0;
uniform float sway_height = 6.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	float phase = dot(NODE_POSITION_WORLD.xz, vec2(0.37, 0.21));
	float h = clamp(VERTEX.y / sway_height, 0.0, 1.3);
	VERTEX.x += sin(TIME * 0.8 + phase) * 0.05 * h * h * wind;
	VERTEX.z += cos(TIME * 0.6 + phase * 1.3) * 0.04 * h * h * wind;
	if (part == 3) {
		VERTEX.x += sin(TIME * 1.5 + UV.y * 4.0 + phase) * 0.09 * UV.y * wind;
		VERTEX.z += cos(TIME * 1.2 + UV.y * 3.0 + phase) * 0.07 * UV.y * wind;
	}
}

void fragment() {
	vec3 col = COLOR.rgb;
	vec3 e = vec3(0.0);
	if (part == 0) {
		col *= 0.82 + 0.3 * noise(vec2(UV.x * 48.0, UV.y * 1.5));
	} else if (part == 1) {
		vec2 q = vec2(UV.x * 20.0, UV.y * 7.0);
		vec2 cell = floor(q);
		vec2 f = fract(q) - 0.5;
		float rnd = hash(cell);
		vec2 off = vec2(hash(cell + 3.1), hash(cell + 7.7)) * 0.5 - 0.25;
		float spot = step(length(f - off), 0.16 + 0.14 * rnd) * step(0.58, rnd) * step(0.12, UV.y);
		col *= 0.8 + 0.25 * UV.y;
		col = mix(col, vec3(0.98, 0.94, 0.86), spot * 0.85);
		e = vec3(0.98, 0.94, 0.86) * spot * 0.25;
	} else if (part == 2) {
		float gx = UV.x * 72.0;
		float g = abs(fract(gx) - 0.5);
		float aa = fwidth(gx) * 1.5;
		float line = (1.0 - smoothstep(0.12 - aa, 0.3 + aa, g)) * (1.0 - clamp(aa * 1.5, 0.0, 0.8));
		float rim = smoothstep(0.35, 1.0, UV.y);
		col = mix(col * 0.35, col, line * 0.8);
		e = COLOR.rgb * line * (0.25 + 0.75 * rim);
	} else {
		e = COLOR.rgb * (0.5 + 0.5 * UV.y);
	}
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = col;
	ROUGHNESS = 0.55;
	EMISSION = e * (0.12 + night * 2.0);
}

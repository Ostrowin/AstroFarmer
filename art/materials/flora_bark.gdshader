shader_type spatial;
// Kora obcych drzew (AlienTree): bruzdy z szumu, opcjonalne pierścienie, świecące żyłki wzdłuż pnia (nocą).
// UV.x dookoła gałęzi (0..1), UV.y wzdłuż (metry). Kolor bazowy z koloru wierzchołków.
// canopy_glow: udawane światło lampionów na górze pnia nocą (bez prawdziwych lamp).

uniform vec3 vein_color : source_color = vec3(0.3, 0.9, 1.0);
uniform float vein_amount = 1.0;
uniform float rings = 0.0;
uniform float ring_width = 0.06;
uniform vec3 canopy_glow : source_color = vec3(0.0);
uniform float night = 0.0;
uniform float wind = 1.0;
uniform float tree_height = 6.0;

varying float vh;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	float wind_phase = dot(NODE_POSITION_WORLD.xz, vec2(0.37, 0.21));
	float h = clamp(VERTEX.y / tree_height, 0.0, 1.3);
	vh = h;
	float s = h * h;
	VERTEX.x += sin(TIME * 0.9 + wind_phase) * 0.12 * s * wind;
	VERTEX.z += cos(TIME * 0.7 + wind_phase * 1.3) * 0.08 * s * wind;
}

void fragment() {
	vec2 uv = vec2(UV.x * 7.0, UV.y * 1.6);
	float ridges = noise(vec2(uv.x * 1.4, uv.y * 0.5)) * 0.6 + noise(uv * vec2(5.0, 1.2)) * 0.4;
	float groove = smoothstep(0.32, 0.6, ridges);
	vec3 col = COLOR.rgb * mix(0.5, 1.12, groove);
	// pierścień = pas przy granicy okresu (d blisko 0,5), szerokość ring_width
	float d = abs(fract(UV.y * 1.4) - 0.5);
	float ring = rings * smoothstep(0.5 - ring_width - 0.025, 0.5 - ring_width + 0.025, d);
	col *= 1.0 - ring * 0.45;
	float vv = abs(fract(UV.x * 3.0 + noise(vec2(UV.y * 0.9, 1.0)) * 0.7) - 0.5);
	float vein = (1.0 - smoothstep(0.015, 0.05, vv)) * vein_amount;
	ALBEDO = mix(col, vein_color * 0.45, vein * 0.4);
	ROUGHNESS = 0.88;
	EMISSION = vein_color * (vein * 0.9 + ring * 0.12) * night + canopy_glow * smoothstep(0.4, 0.95, vh) * night * 0.8 * col;
}

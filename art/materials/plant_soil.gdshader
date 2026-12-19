// Krążek ziemi pod rośliną na farmie (Plant._soil, CylinderMesh r ≈ 0,4 m). Jeden materiał dla wszystkich roślin,
// stan każdej przychodzi przez parametry egzemplarza (Plant._update_status_visuals):
//   wet    0..1 - woda wsiąka od łodygi na zewnątrz (animowane przy podlaniu), mokra ziemia jest ciemna i błyszczy,
//   cracks 0..1 - spragniona roślina: sucha, jasna ziemia pęka w wielokąty,
//   ripe   0..1 - gotowa do zbioru: pulsujący złoty pierścień i promienie w ziemi, nocą mocniejsze,
//   phase       - faza rośliny (pulsowanie i wzór każdej rośliny inny).
// Brzeg krążka poszarpany szumem (zamiast dziesięciokąta siatki).
shader_type spatial;

#include "res://art/materials/common.gdshaderinc"

instance uniform float wet = 0.0;
instance uniform float cracks = 0.0;
instance uniform float ripe = 0.0;
instance uniform float phase = 0.0;
uniform vec3 dry_color : source_color = vec3(0.55, 0.42, 0.3);
uniform vec3 wet_color : source_color = vec3(0.15, 0.085, 0.06);
uniform vec3 ripe_color : source_color = vec3(1.0, 0.78, 0.32);
uniform float radius = 0.4;

varying vec3 lp;

void vertex() {
	lp = VERTEX;
}

// Odległość do krawędzi komórek Voronoi (F2 - F1): wąskie doliny = szczeliny w suchej ziemi.
float crack_dist(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = vec2(hash(i + g), hash(i + g + 17.3));
			float d = length(g + o - f);
			if (d < d1) {
				d2 = d1;
				d1 = d;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return d2 - d1;
}

void fragment() {
	vec2 p = lp.xz;
	float r = length(p) / radius;
	vec2 dir = p / max(length(p), 1e-4);
	float seed = phase * 7.0;
	float rim = 0.84 + 0.12 * noise(dir * 2.2 + seed);
	if (r > rim) {
		discard;
	}

	// Woda: front wsiąkania idzie od łodygi do brzegu, z ciemniejszym, wilgotnym pasem na froncie.
	float front = wet * 1.25 - 0.1 + 0.14 * (noise(p * 9.0 + seed) - 0.5);
	float w = smoothstep(front + 0.06, front - 0.06, r);
	float band = (1.0 - smoothstep(0.0, 0.07, abs(r - front))) * step(0.01, wet) * (1.0 - step(0.99, wet));

	float clod = noise(p * 14.0 + seed);
	vec3 dry = dry_color * (0.85 + 0.3 * clod);
	float c = crack_dist(p * 7.0 + seed);
	float crack = (1.0 - smoothstep(0.03, 0.09, c)) * cracks * (1.0 - w) * smoothstep(rim, rim - 0.12, r);
	dry = mix(dry, dry_color * 0.32, crack);
	vec3 col = mix(dry, wet_color * (0.8 + 0.4 * clod), w);
	col *= 1.0 - band * 0.35;
	// Kopczyk: ziemia ciemniejsza przy łodydze.
	col *= 0.85 + 0.15 * smoothstep(0.0, 0.6, r);

	// Dojrzała: pierścień tuż przed brzegiem i promienie do środka, pulsują w rytmie rośliny.
	float pulse = 0.55 + 0.45 * sin(TIME * 2.2 + phase * 6.2832);
	float ring_r = rim - 0.1;
	float ring = 1.0 - smoothstep(0.0, 0.06, abs(r - ring_r));
	float rays = smoothstep(0.62, 0.9, noise(dir * 6.0 + seed)) * smoothstep(0.2, ring_r, r) * (1.0 - step(ring_r, r));
	float glow = (ring + rays * 0.6) * ripe * pulse;

	ALBEDO = mix(col, ripe_color * 0.6, glow * 0.4);
	ROUGHNESS = mix(0.95, 0.5, w) - w * 0.15 * smoothstep(0.6, 0.8, noise(p * 22.0 + seed));
	SPECULAR = mix(0.3, 0.4, w);
	EMISSION = ripe_color * glow * mix(1.0, 2.4, night);
}

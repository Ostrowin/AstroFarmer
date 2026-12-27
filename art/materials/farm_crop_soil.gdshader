// Kopczyk ziemi pod rośliną w nowym wyglądzie farmy. Te same parametry egzemplarza co plant_soil.gdshader:
// wet 0..1 (woda wsiąka od łodygi), cracks 0..1 (sucha ziemia pęka), ripe 0..1 (złoty pierścień), phase.
shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://art/materials/common.gdshaderinc"
#include "res://art/materials/look.gdshaderinc"

instance uniform float wet = 0.0;
instance uniform float cracks = 0.0;
instance uniform float ripe = 0.0;
instance uniform float phase = 0.0;
uniform vec3 dry_color : source_color = vec3(0.80, 0.58, 0.50);
uniform vec3 wet_color : source_color = vec3(0.33, 0.17, 0.27);
uniform vec3 ripe_color : source_color = vec3(1.0, 0.70, 0.20);
uniform float radius = 0.46;

varying vec3 lp;

void vertex() {
	lp = VERTEX;
}

float crack_dist(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			float d = length(g + vec2(hash(i + g), hash(i + g + 17.3)) - f);
			d2 = min(d2, max(d, d1));
			d1 = min(d1, d);
		}
	}
	return d2 - d1;
}

void fragment() {
	vec2 p = lp.xz;
	float r = length(p) / radius;
	vec2 dir = p / max(length(p), 1e-4);
	float seed = phase * 7.0;
	float rim = 0.86 + 0.13 * noise(dir * 2.0 + seed);
	if (r > rim) {
		discard;
	}
	vec3 t = texture(look_paint_tex, p * 0.8 + phase).rgb;
	float w = wet > 0.001 ? smoothstep(0.05, -0.05, r - wet * 1.25 + 0.1 - 0.14 * (t.r - 0.5)) : 0.0;
	vec3 dry = dry_color * mix(vec3(0.76, 0.68, 0.76), vec3(1.0), smoothstep(0.42, 0.52, t.r));
	if (cracks > 0.0) {
		dry = mix(dry, dry_color * vec3(0.32, 0.22, 0.32), (1.0 - smoothstep(0.05, 0.11, crack_dist(p * 5.0 + seed))) * cracks * smoothstep(rim, rim - 0.15, r));
	}
	vec3 damp = wet_color * mix(vec3(0.72), vec3(1.15), smoothstep(0.42, 0.52, t.r));
	damp = mix(damp, vec3(0.20, 0.24, 0.42), smoothstep(0.56, 0.62, t.r) * 0.6);
	ALBEDO = mix(dry, damp, w);
	float pulse = 0.55 + 0.45 * sin(TIME * 2.2 + phase * 6.2832);
	float ring = (1.0 - smoothstep(0.05, 0.075, abs(r - rim + 0.12))) * ripe;
	ALBEDO = mix(ALBEDO, ripe_color, ring);
	AO = mix(0.6, 1.0, smoothstep(0.1, 0.6, r));
	ROUGHNESS = 1.0;
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// Nocą mokra ziemia ma chłodny połysk, inaczej zlewa się z tłem.
	EMISSION = ALBEDO * look_ambient(n) * AO + (vec3(0.03, 0.05, 0.13) + vec3(0.03, 0.09, 0.2) * smoothstep(0.52, 0.6, t.r)) * w * night + dry * vec3(0.30, 0.24, 0.20) * (1.0 - w) * night * (1.0 - ripe) + ripe_color * ring * pulse * mix(0.25, 0.8, night);
}

void light() {
	LOOK_LIGHT(0.0)
}

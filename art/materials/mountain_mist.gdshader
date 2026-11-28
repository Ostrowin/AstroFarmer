shader_type spatial;
// Mgła u podnóża gór i chmury zaczepione o szczyty (MountainGen). `part`:
//   0 kłęby mgły wokół podnóża ("karty mgły"): każdy kłąb to czworokąt obracany do kamery wokół pionu,
//     VERTEX = środek kłębu, UV = róg (0..1), UV2 = połowa szerokości i wysokości; wolno dryfuje i oddycha,
//   1 chmura soczewkowa: UV.y = odległość od środka dysku (0..1), UV2 = środek dysku (x, z) w przestrzeni obiektu;
//     dysk obraca się wolno wokół własnej osi i lekko oddycha.
// Miękkie przecięcie z terenem (głębia sceny). Nocą mgła świeci słabo kolorem świecenia góry
// (zarodniki w powietrzu). Mgła odległości jak w mountain.gdshader (FOG). W gęstej mgle (bagno w dzień) kłąb
// i chmura i tak zlewają się z mgłą: zanikają, a kłąb w pełnej mgle nie rozwija się w czworokąt (zero pikseli).
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled;

uniform int part = 0;
uniform float night = 0.0;
uniform vec3 glow : source_color = vec3(0.3, 0.95, 1.0);
uniform vec3 tint : source_color = vec3(1.0, 0.95, 0.98);
uniform float opacity = 0.55;
uniform vec3 fog_color : source_color = vec3(0.8, 0.68, 0.86);
uniform float fog_density = 0.004;
uniform float night_fog = 0.0024;
uniform float detail_fog = 0.8;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

varying vec3 wpos;
varying vec3 lpos;
varying float vup;
varying float vseed;
varying float vfade;

// 1 = widać, 0 = całkiem w mgle (trochę później niż detal skały w mountain.gdshader, patrz detail_fog)
float fog_fade(vec3 world, vec3 cam) {
	float dens = mix(fog_density, night_fog, night);
	float f = 1.0 - exp(-length(cam - world) * dens);
	return 1.0 - smoothstep(detail_fog + 0.04, detail_fog + 0.15, f);
}

float hash3(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float noise3(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { return noise3(p) * 0.5 + noise3(p * 2.1) * 0.3 + noise3(p * 4.3) * 0.2; }

void vertex() {
	float phase = dot(NODE_POSITION_WORLD.xz, vec2(0.013, 0.021)) * 7.0;
	if (part == 1) {
		vec2 c = UV2;
		vec2 d = VERTEX.xz - c;
		float a = TIME * 0.025 + phase;
		float breathe = 1.0 + 0.04 * sin(TIME * 0.21 + phase);
		d = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * d * breathe;
		VERTEX.xz = c + d;
		VERTEX.y += sin(TIME * 0.17 + phase) * 1.5;
		vfade = fog_fade((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	} else {
		vseed = fract(sin(dot(VERTEX, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
		vec3 center = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vfade = fog_fade(center, CAMERA_POSITION_WORLD);
		if (vfade > 0.0) {
			vec3 to_cam = inverse(mat3(MODEL_MATRIX)) * (CAMERA_POSITION_WORLD - center);
			vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), to_cam));
			vec2 corner = UV * 2.0 - 1.0;
			float breathe = 1.0 + 0.08 * sin(TIME * 0.23 + vseed * 40.0);
			VERTEX += right * (corner.x * UV2.x * breathe + sin(TIME * 0.07 + vseed * 6.28) * UV2.x * 0.25);
			VERTEX.y += corner.y * UV2.y * breathe;
		}
	}
	lpos = VERTEX;
	vup = NORMAL.y;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (vfade <= 0.0) {
		discard;
	}
	float dist = length(VERTEX);
	vec3 flow = vec3(TIME * 0.6, 0.0, TIME * 0.35);
	float n;
	float a;
	if (part == 0) {
		vec2 c = UV * 2.0 - 1.0;
		n = fbm(vec3(UV * vec2(2.2, 1.4) + vec2(TIME * 0.012, -TIME * 0.008) + vseed * 13.0, vseed * 7.0));
		float r = length(c * vec2(1.0, 1.1)) + (n - 0.5) * 0.7;
		a = (1.0 - smoothstep(0.3, 1.0, r)) * smoothstep(0.2, 0.6, n + 0.1);
	} else {
		n = fbm(lpos * 0.035 + flow * 0.01);
		float edge = 1.0 - smoothstep(0.55, 1.0, UV.y + (n - 0.5) * 0.5);
		a = edge * smoothstep(0.25, 0.6, n);
	}
	// miękkie przecięcie z terenem i górą
	float depth = texture(depth_tex, SCREEN_UV).r;
	vec4 ndc = vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	vec4 vp = INV_PROJECTION_MATRIX * ndc;
	float scene_z = -vp.z / vp.w;
	a *= clamp((scene_z + VERTEX.z) / 14.0, 0.0, 1.0);
	vec3 day = part == 0 ? mix(fog_color, tint, 0.55) * (0.92 + 0.12 * n) : mix(fog_color, tint, 0.85) * (0.8 + 0.28 * vup + 0.08 * n);
	vec3 nightc = glow * (part == 0 ? 0.015 + 0.04 * n : 0.01 + 0.015 * n);
	ALBEDO = mix(day, nightc, night);
	ALPHA = clamp(a * opacity * mix(1.0, 0.7, night) * vfade, 0.0, 1.0);
	float dens = mix(fog_density, night_fog, night);
	FOG = vec4(fog_color, 1.0 - exp(-dist * dens));
}

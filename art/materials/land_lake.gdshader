// Wielkie jezioro w nowym wyglądzie: odbija niebo i góry (namalowane z ich położenia, bez drugiego rysowania świata),
// przy brzegu jaśniejsza woda i miękkie, przerywane linie. Nieprzezroczyste.
// COLOR.r: 0 = daleko od brzegu, 1 = sam brzeg (ostatnie 14 m).
shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://art/materials/common.gdshaderinc"
#include "res://art/materials/look.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.13, 0.3, 0.66);
uniform vec3 shallow : source_color = vec3(0.27, 0.56, 0.86);
uniform vec3 shine : source_color = vec3(0.93, 0.9, 1.0);
uniform vec3 sky_low = vec3(0.7, 0.8, 1.0);   // liniowe, kolor dali i nieba; podaje skrypt co klatkę
uniform vec3 sky_top = vec3(0.1, 0.3, 0.8);
uniform vec4 peaks[8];                        // góry do odbicia: x, z, połowa szerokości, wysokość
uniform vec4 peak_tint[8] : source_color;     // kolor, a = 1: okrągła (muszla, kopuła), 0: wieża
uniform int peak_count = 0;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float edge = COLOR.r;
	float dist = length(VERTEX);
	vec2 flow = vec2(TIME * 0.05, -TIME * 0.035);
	vec3 a = texture(look_paint_tex, world.xz / 19.0 + flow * 0.4).rgb;
	vec3 b = texture(look_paint_tex, world.zx / 7.0 - flow).rgb;
	float ripple = a.r * 0.6 + b.r * 0.4;
	// Fale: z daleka drobniejsze, żeby odbicia gór były spokojne i tylko lekko połamane w poziome pasy.
	vec2 tilt = (vec2(a.g, b.g) - 0.5) * 0.14 + vec2(0.0, sin(world.z * 1.1 + a.b * 7.0 + TIME * 0.9)) * 0.012;
	vec3 eye = normalize(world - CAMERA_POSITION_WORLD);
	vec3 r = normalize(reflect(eye, normalize(vec3(tilt.x, 1.0, tilt.y))));
	r.y = abs(r.y);
	float flat_len = max(length(r.xz), 0.001);
	vec2 d = r.xz / flat_len;
	vec3 mirror = mix(sky_low, sky_top, smoothstep(0.05, 0.75, r.y));
	for (int i = 0; i < peak_count; i++) {
		vec2 to = peaks[i].xy - world.xz;
		float along = dot(to, d);
		if (along > 0.0) {
			float side = abs(to.x * d.y - to.y * d.x) / peaks[i].z;
			float high = r.y / flat_len * along / peaks[i].w;
			float round_top = sqrt(max(1.0 - side * side, 0.0));
			float tower = (1.0 - smoothstep(0.42, 0.5, side)) + (1.0 - smoothstep(0.9, 1.0, side)) * 0.45;
			float top = mix(min(tower, 1.0), round_top, peak_tint[i].a);
			float body = smoothstep(0.03, -0.03, high - top) * step(side, 1.0);
			mirror = mix(mirror, mix(sky_low, peak_tint[i].rgb * (look_up * 0.5 + 0.12), 0.35 + 0.4 * clamp(high, 0.0, 1.0)), body);
		}
	}
	vec3 body = mix(deep, shallow, smoothstep(0.35, 1.0, edge + (ripple - 0.5) * 0.6));
	body = mix(body, body * 1.25, smoothstep(0.53, 0.6, ripple));
	float fres = clamp(pow(1.0 - clamp(-eye.y, 0.0, 1.0), 4.0) * 1.1 + 0.08, 0.0, 0.92);
	// Trzy szerokie linie, które powoli idą do brzegu; przerywane plamami farby.
	float roll = fract(edge * 2.4 - TIME * 0.07);
	float line = smoothstep(0.0, 0.1, roll) * smoothstep(0.26, 0.1, roll) * smoothstep(0.35, 0.95, edge) * smoothstep(0.45, 0.6, a.r * 0.5 + b.g * 0.5);
	float foam = smoothstep(0.955, 0.985, edge + (b.g - 0.5) * 0.03);
	// Błyski w stronę tarczy: duże plamy, nie iskry.
	float glint = pow(max(dot(r, normalize(look_dir)), 0.0), 60.0) * smoothstep(0.48, 0.62, b.r) * mix(1.0, 0.35, night);
	ALBEDO = body * (1.0 - fres);
	ROUGHNESS = 1.0;
	EMISSION = ALBEDO * look_ambient(vec3(0.0, 1.0, 0.0)) + mirror * fres
		+ shine * (line * 0.3 + foam * 0.45) * mix(1.0, 0.16, night) * (look_up * 0.5 + 0.25)
		+ shine * glint * 0.8 + look_wave(world, 0.8) + shallow * line * night * 0.12;
}

void light() {
	LOOK_LIGHT(0.0)
}

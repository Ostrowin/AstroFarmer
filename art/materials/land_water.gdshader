// Mały staw w nowym wyglądzie: malowana woda z jasnym brzegiem, pierścieniami od kropli i odbiciem nieba. Nieprzezroczysta.
// COLOR.r = 1 przy brzegu, 0 na środku.
shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://art/materials/common.gdshaderinc"
#include "res://art/materials/look.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.13, 0.3, 0.66);
uniform vec3 shallow : source_color = vec3(0.27, 0.56, 0.86);
uniform vec3 shine : source_color = vec3(0.93, 0.9, 1.0);

varying vec3 op;

void vertex() {
	op = VERTEX;
	VERTEX.y += (sin(TIME * 1.1 + op.x * 1.7) + cos(TIME * 0.9 + op.z * 1.9)) * 0.008;
}

// Pierścień od kropli, która co kilka sekund spada w inne miejsce.
float drip(float seed) {
	float beat = TIME / 3.7 + seed;
	float id = floor(beat);
	float age = fract(beat);
	vec2 at = (vec2(hash1(id + seed * 7.0), hash1(id * 1.7 + seed * 3.0)) - 0.5) * 2.4;
	float d = length(op.xz - at) - age * 1.5;
	return smoothstep(0.07, 0.0, abs(d)) * (1.0 - age) * (1.0 - age);
}

void fragment() {
	float edge = COLOR.r;
	vec2 flow = vec2(TIME * 0.018, -TIME * 0.013);
	vec3 a = texture(look_paint_tex, op.xz / 5.0 + flow).rgb;
	vec3 b = texture(look_paint_tex, op.zx / 3.1 - flow * 1.4).rgb;
	float ripple = (a.r + b.r) * 0.5;
	vec3 col = mix(deep, shallow, smoothstep(0.5, 1.05, edge + (ripple - 0.5) * 0.7));
	// Dwa miękkie progi: duże, malowane plamy jaśniejszej wody.
	col = mix(col, col * 1.28 + vec3(0.02, 0.04, 0.05), smoothstep(0.53, 0.6, ripple));
	// Wąski jaśniejszy brzeg i szeroka, miękka, przerywana linia; najmocniejszy turkus zostaje w bramie.
	float foam = smoothstep(0.9, 0.99, edge);
	float at = atan(op.z, op.x);
	float broken = smoothstep(-0.25, 0.45, sin(at * 3.0 + TIME * 0.16) + 0.5 * sin(at * 7.0 - TIME * 0.11));
	float line = smoothstep(0.075, 0.0, abs(edge - 0.79 + sin(TIME * 0.7 + at * 2.0) * 0.022)) * broken;
	float rings = drip(0.0) + drip(0.37) + drip(0.71);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	col = mix(col, shine, clamp(foam * 0.5 + line * 0.34 + rings * 0.55 + fres * 0.35, 0.0, 0.9));
	ALBEDO = col;
	ROUGHNESS = 1.0;
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	EMISSION = col * look_ambient(vec3(0.0, 1.0, 0.0)) + look_wave(world, 0.8) + shallow * (foam * 0.5 + rings * 0.6 + line * 0.35) * night * 0.8;
}

void light() {
	LOOK_LIGHT(0.0)
}

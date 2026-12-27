// Dym z komina chatki: kłęby w MultiMesh, ruch liczy shader. Na dole zwarte, wyżej luźne, coraz bledsze i większe.
shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
#include "res://art/materials/common.gdshaderinc"
#include "res://art/materials/look.gdshaderinc"

uniform float lit;
uniform float count = 12.0;

varying float age;

void vertex() {
	float i = float(INSTANCE_ID);
	float own = fract(sin(i * 12.9898) * 43758.5453);
	age = fract(TIME * 0.075 + i / count);
	float a = i * 2.4;
	vec3 path = vec3(age * age * 1.7 + sin(age * 6.0 + TIME * 0.4) * 0.16 * age, age * 3.4 - 0.15, age * 0.35);
	path += vec3(cos(a), 0.4 * sin(a * 1.7), sin(a)) * 0.42 * age;
	float turn = a + TIME * 0.15;
	mat2 spin = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
	VERTEX.xz = spin * VERTEX.xz;
	NORMAL.xz = spin * NORMAL.xz;
	VERTEX = VERTEX * mix(0.17, 0.62, pow(age, 0.7)) * mix(0.75, 1.2, own) + path;
}

void fragment() {
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y * 0.5 + 0.5;
	vec3 day = mix(vec3(0.62, 0.62, 0.80), vec3(1.0, 0.97, 0.98), smoothstep(0.15, 0.8, up));
	vec3 dark = mix(vec3(0.08, 0.09, 0.20), vec3(0.24, 0.26, 0.46), up);
	ALBEDO = mix(day, dark, lit);
	// Brzeg kłębu miękki, całość rzednie ku górze.
	ALPHA = smoothstep(0.05, 0.75, abs(dot(NORMAL, VIEW))) * pow(1.0 - age, 1.3) * smoothstep(0.0, 0.05, age) * 0.9;
}

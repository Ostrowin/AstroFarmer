// Wieczna śnieżyca nad kotłem na szczycie (FogVolume, elipsoida). Gęsta w środku, poszarpany brzeg,
// smugi wzdłuż wiatru przesuwają się z czasem. `strength` skaluje całość (nocą ciemniejsza barwa przez albedo).
shader_type fog;

uniform sampler3D noise3d : repeat_enable;
uniform float density = 0.1;
uniform vec3 albedo : source_color = vec3(0.86, 0.9, 0.96);
#include "res://art/materials/common.gdshaderinc"
uniform float speed = 6.0;

void fog() {
	vec3 uvw = UVW;                       // 0..1 w obrębie objętości
	vec3 q = (uvw - 0.5) * 2.0;
	q.y = (q.y + 0.35) * 1.15;
	float r = length(q);
	vec3 wp = WORLD_POSITION;
	vec3 flow = vec3(wind_dir.x, 0.0, wind_dir.y) * TIME * speed;
	vec3 sp = (wp - flow) * vec3(0.012, 0.03, 0.012);
	float n = texture(noise3d, sp).r;
	float n2 = texture(noise3d, sp * 2.7 + vec3(0.3)).r;
	float edge = (n * 0.7 + n2 * 0.3) * 0.9 + (1.0 - r) * 0.95;
	DENSITY = smoothstep(0.72, 1.15, edge) * density;
	ALBEDO = albedo;
}

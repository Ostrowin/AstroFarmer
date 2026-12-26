// Powietrze nowego wyglądu (LookAir): miękkie płaty mgły przy ziemi i smugi światła od tarczy.
// Płaskie kartki zwrócone do kamery; znikają łagodnie przy kamerze, na skraju zasięgu i tam, gdzie stykają się z czymś.
shader_type spatial;
render_mode world_vertex_coords, unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

#include "res://art/materials/common.gdshaderinc"
#include "res://art/materials/look.gdshaderinc"

uniform vec3 tone = vec3(0.5);       // kolor liniowy, z jasnością (LookAir.paint)
uniform float strength = 0.3;
uniform bool shaft = false;          // false = płat mgły, true = smuga światła
uniform vec2 near = vec2(8.0, 15.0); // od ilu metrów widać i od ilu w pełni (blisko nic nie zasłania)
uniform vec2 far = vec2(48.0, 60.0); // gdzie zaczyna i kończy zanikać
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;

varying flat vec2 seed;
varying flat float seen;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	seed = INSTANCE_CUSTOM.xy;
	vec3 to_cam = CAMERA_POSITION_WORLD - at;
	float dist = length(to_cam);
	seen = smoothstep(near.x, near.y, dist) * (1.0 - smoothstep(far.x, far.y, dist));
	vec3 side = normalize(vec3(to_cam.z, 0.0, -to_cam.x) + vec3(1e-4, 0.0, 0.0));
	vec3 up = vec3(0.0, 1.0, 0.0);
	seen *= INSTANCE_CUSTOM.a;
	if (shaft) {
		// Smugi rozchodzą się od tarczy: góra każdej chyli się w jej stronę. Widać je tylko, gdy patrzymy w stronę tarczy.
		up = normalize(vec3(0.0, 1.0, 0.0) + side * clamp(dot(side.xz, normalize(look_dir.xz + vec2(1e-4))) * 1.3, -0.6, 0.6));
		vec2 look = normalize(-INV_VIEW_MATRIX[2].xz + vec2(1e-4));
		seen *= smoothstep(0.35, 0.85, dot(look, normalize(look_dir.xz + vec2(1e-4))));
	}
	vec3 p = at + side * (UV.x - 0.5) * size.x + up * (0.5 - UV.y) * size.y;
	VERTEX = seen > 0.0 ? p : at;  // niewidoczna kartka nie zajmuje pikseli
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float a;
	if (shaft) {
		float cloud = texture(look_paint_tex, vec2(UV.x * 0.35 + seed.x + TIME * 0.004, seed.y)).r;
		a = smoothstep(1.0, 0.0, abs(q.x)) * smoothstep(1.0, 0.2, q.y) * smoothstep(-1.0, -0.6, q.y) * smoothstep(0.3, 0.7, cloud);
	} else {
		float cloud = texture(look_paint_tex, UV * vec2(0.4, 0.06) + seed + vec2(TIME * 0.003, 0.0)).r;
		a = smoothstep(1.0, 0.0, length(q)) * smoothstep(0.0, 0.7, cloud);
	}
	// Bez twardej linii tam, gdzie kartka przecina ziemię, wodę albo pień; tuż przed ciemnym pniem mgła jest słabsza.
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	float gap = VERTEX.z - behind.z / behind.w;
	ALBEDO = tone;
	ALPHA = clamp(a * strength * seen * clamp(gap * 0.3, 0.0, 1.0), 0.0, 1.0);
}

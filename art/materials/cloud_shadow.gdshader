// Cienie chmur na całym świecie naraz (Clouds): jeden prostokąt na ekranie, rysowany zaraz po nieprzezroczystych
// obiektach i przed mgłami i wodą. Z bufora głębi odtwarza punkt świata, patrzy z niego w stronę słońca na warstwę chmur
// i mnoży kolor. Koszt: jeden odczyt głębi i jeden szumu na piksel, bez map cieni i bez zmian w materiałach.
shader_type spatial;
render_mode unshaded, blend_mul, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;

#include "res://art/materials/clouds.gdshaderinc"

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
uniform vec3 shade = vec3(0.3, 0.37, 0.66);  // kolor w pełnym cieniu (mnożnik)
uniform float strength = 1.0;
uniform float fog = 0.002;                   // w mgle cień znika razem z ziemią

// Nowy wygląd (Clouds.cast_look): brzeg jak malowana plama, bez cienia na ścianach odwróconych od słońca, na dalekich
// górach i na świecącym portalu. Stary wygląd ma painted = 0.
uniform float painted = 0.0;
uniform vec4 keep = vec4(0.0);  // środek i promień miejsca bez cienia (portal)

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float depth = textureLod(depth_tex, SCREEN_UV, 0.0).r;
	if (depth <= 0.0) {
		discard;  // niebo
	}
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	view.xyz /= view.w;
	vec3 world = (INV_VIEW_MATRIX * vec4(view.xyz, 1.0)).xyz;
	// Rozmyty poziom mipmapy = miękki brzeg cienia bez dodatkowych odczytów.
	float n = textureLod(cloud_tex, cloud_uv(world, sun_dir), 2.0).r;
	float s;
	if (painted > 0.0) {
		n += (textureLod(cloud_tex, world.xz / 38.0, 1.0).r - 0.5) * 0.13;
		s = smoothstep(cloud_cut - 0.02, cloud_cut + 0.008, n) * strength;
		vec3 normal = normalize(cross(dFdy(world), dFdx(world)));
		normal *= sign(dot(normal, CAMERA_POSITION_WORLD - world));
		s *= mix(0.35, 1.0, smoothstep(-0.1, 0.25, dot(normal, sun_dir)));
		s *= 1.0 - smoothstep(110.0, 170.0, length(view.xyz));
		s *= smoothstep(keep.w * 0.95, keep.w * 1.1 + 0.001, distance(world, keep.xyz));
	} else {
		s = smoothstep(cloud_cut - 0.01, cloud_cut + 0.06, n) * strength;
	}
	s *= exp(-length(view.xyz) * fog) * (1.0 - smoothstep(CLOUD_H * 0.5, CLOUD_H * 0.9, world.y));
	ALBEDO = mix(vec3(1.0), shade, s);
}

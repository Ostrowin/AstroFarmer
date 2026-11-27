shader_type spatial;
// Kontury z bufora głębi i normalnych (pełnoekranowy quad przy kamerze).
// Rysuje tylko linie (ALPHA = maska), resztę obrazu zostawia; obróbkę koloru robi potem warstwa 2D.
render_mode unshaded, fog_disabled, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, blend_mix;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D normal_tex : hint_normal_roughness_texture, filter_nearest;
uniform vec4 ink : source_color = vec4(0.07, 0.05, 0.1, 1.0);
uniform float thickness = 1.5;
uniform float depth_k = 0.06;
uniform float normal_k = 0.35;
uniform float strength = 1.0;
uniform float fade_far = 90.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float lin_depth(vec2 uv, mat4 inv_proj) {
	float d = texture(depth_tex, uv).r;
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	return -v.z / v.w;
}

vec3 nrm(vec2 uv) {
	return normalize(texture(normal_tex, uv).xyz * 2.0 - 1.0);
}

void fragment() {
	vec2 px = thickness / VIEWPORT_SIZE;
	float c = lin_depth(SCREEN_UV, INV_PROJECTION_MATRIX);
	vec3 n0 = nrm(SCREEN_UV);
	float e = 0.0;
	vec2 offs[8] = vec2[](vec2(1, 0), vec2(-1, 0), vec2(0, 1), vec2(0, -1), vec2(1, 1), vec2(-1, -1), vec2(1, -1), vec2(-1, 1));
	for (int i = 0; i < 8; i++) {
		vec2 uv = SCREEN_UV + offs[i] * px;
		float d = lin_depth(uv, INV_PROJECTION_MATRIX);
		// linia tylko po bliższej stronie krawędzi
		if (d - c > c * depth_k) e = 1.0;
		if (c < 400.0 && 1.0 - dot(n0, nrm(uv)) > normal_k) e = max(e, 0.75);
	}
	float fade = 1.0 - smoothstep(fade_far * 0.45, fade_far, c);
	ALBEDO = ink.rgb;
	ALPHA = e * strength * fade;
}

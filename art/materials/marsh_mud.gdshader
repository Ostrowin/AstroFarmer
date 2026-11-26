// Błotne jezioro areny Bogmawa: gęste, matowe błoto, tylko mokre smugi lśnią; powoli rozchodzące się kręgi
// od środka (tam czeka boss) i pojedyncze bąble.
shader_type spatial;

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 c_dark : source_color = vec3(0.035, 0.03, 0.018);
uniform vec3 c_light : source_color = vec3(0.09, 0.075, 0.04);
uniform vec2 center = vec2(0.0);

varying vec3 wp;

float n(vec2 p, float meters) {
	return texture(noise_tex, p / meters).r;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wp.xz;
	float v = n(p, 7.0);
	ALBEDO = mix(c_dark, c_light, smoothstep(0.35, 0.65, v)) * (0.85 + 0.3 * n(p, 1.5));
	float d = length(p - center);
	float rings = pow(0.5 + 0.5 * sin(d * 2.2 - TIME * 1.1), 6.0) * (1.0 - smoothstep(2.0, 9.0, d));
	ROUGHNESS = mix(mix(0.85, 0.35, smoothstep(0.48, 0.55, n(p + 9.0, 5.0))), 0.15, rings);
	SPECULAR = 0.3;
	float e = 0.3;
	float h0 = n(p, 2.0);
	vec3 nw = normalize(vec3(-(n(p + vec2(e, 0.0), 2.0) - h0) / e * 0.6, 1.0, -(n(p + vec2(0.0, e), 2.0) - h0) / e * 0.6));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
}

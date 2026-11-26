// Mgła Bagien Mgieł jako koc na wodzie (FogVolume, mgła wolumetryczna Godota):
// gęsta do ok. 1 m nad wodą, wierzch faluje (0,9-2,3 m) razem z plamami szumu, który powoli dryfuje.
// Kolor i poświatę ustawia skrypt wyprawy wg pory doby (w dzień mleczna, nocą chłodniejsza).
shader_type fog;

uniform sampler3D noise3d : repeat_enable;
uniform float density = 0.6;
uniform vec3 albedo : source_color = vec3(0.92, 0.92, 0.8);
uniform vec3 emission : source_color = vec3(0.0);
uniform float base_y = 0.2;
uniform float top_y = 1.6;

void fog() {
	vec3 p = WORLD_POSITION;
	vec3 q = vec3(p.x * 0.011 + TIME * 0.0035, p.y * 0.04, p.z * 0.011 + TIME * 0.0025);
	float nz = texture(noise3d, q).r;
	float zmod = p.y - (nz - 0.5) * 1.5;
	float layer = pow(clamp((top_y - zmod) / (top_y - base_y), 0.0, 1.0), 1.3);
	float patch = mix(0.15, 1.2, smoothstep(0.32, 0.68, nz));
	DENSITY = density * layer * patch;
	ALBEDO = albedo;
	EMISSION = emission * layer * patch;
}

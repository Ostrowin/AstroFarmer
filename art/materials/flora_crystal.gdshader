shader_type spatial;
// Kryształy z RockGen: kolor z wierzchołków, szkliste odbicia, jaśniejsze krawędzie (fresnel),
// słabe świecenie w dzień i mocne nocą.

#include "res://art/materials/common.gdshaderinc"

void fragment() {
	float f = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
	vec3 c = COLOR.rgb;
	ALBEDO = c * 0.55;
	ROUGHNESS = 0.12;
	SPECULAR = 0.9;
	EMISSION = c * (0.12 + f * 0.7) * (0.35 + night * 2.4);
}

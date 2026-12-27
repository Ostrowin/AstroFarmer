// Drobinki światła przy uprawie z mutacją Glowing: kilka kulek krąży i unosi się (tools/farm_models/crops.gd).
// UV.x = faza drobinki, UV.y = odległość od osi.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
instance uniform vec4 tint : source_color = vec4(1.0);

void vertex() {
	float t = fract(TIME * 0.16 + UV.x);
	float a = UV.x * 40.0 + TIME * 0.5;
	VERTEX = VERTEX * sin(t * PI) + vec3(cos(a) * UV.y, 0.25 + t * 1.25, sin(a) * UV.y);
}

void fragment() {
	ALBEDO = mix(tint.rgb, vec3(1.0), 0.45) * 1.5;
}

shader_type canvas_item;
// Szron na brzegach ekranu przy niskim cieple (wychłodzenie na Mroźnych Szczytach, ExpeditionHud.set_frost).
// amount 0 = nic, 1 = gruba ramka szronu z jaśniejszymi żyłkami; brzeg faluje szumem i lekko pełznie.

uniform float amount = 0.0;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 c = (uv - 0.5) * vec2(1.6, 1.0);
	float r = length(c);
	float drift = TIME * 0.004;
	float n = texture(noise_tex, uv * 3.0 + drift).r * 0.6 + texture(noise_tex, uv * 9.0 - drift).r * 0.4;
	float edge = smoothstep(0.92 - amount * 0.55, 1.02, r + (n - 0.5) * 0.35);
	float veins = smoothstep(0.47, 0.5, n) * (1.0 - smoothstep(0.5, 0.53, n));
	vec3 col = mix(vec3(0.8, 0.9, 1.0), vec3(1.0), veins);
	COLOR = vec4(col, edge * 0.85 * smoothstep(0.0, 0.15, amount));
}

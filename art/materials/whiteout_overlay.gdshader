shader_type canvas_item;
// Zamieć na Mroźnych Szczytach (ExpeditionHud.set_whiteout): smugi śniegu biegną poziomo przez brzegi ekranu
// (zapowiedź i sama zamieć), a `blind` to biel z fioletowymi żyłkami, gdy Echoveil owinie farmera skrzydłami.

uniform float streaks = 0.0;
uniform float blind = 0.0;
uniform float wind = 1.0;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 c = (uv - 0.5) * vec2(1.6, 1.0);
	float r = length(c);
	// Smugi: rozciągnięty szum przesuwany z wiatrem, gęściej przy brzegach.
	vec2 s_uv = vec2(uv.x * 1.2 - TIME * 0.9 * wind, uv.y * 14.0);
	float s = texture(noise_tex, s_uv).r * 0.6 + texture(noise_tex, s_uv * vec2(2.3, 1.7) + 0.3).r * 0.4;
	float lines = smoothstep(0.58, 0.7, s);
	float edge = smoothstep(0.25, 0.95, r);
	float a = lines * edge * streaks * 0.75 + edge * streaks * 0.25;
	vec3 col = vec3(0.92, 0.95, 1.0);
	// Owinięcie: biel z wnętrza skrzydła, żyłki pulsują fioletem.
	float n = texture(noise_tex, uv * 2.5 + TIME * 0.02).r;
	float veins = smoothstep(0.47, 0.5, n) * (1.0 - smoothstep(0.5, 0.53, n));
	vec3 wing = mix(vec3(0.88, 0.9, 1.0), vec3(0.72, 0.5, 1.0), veins * (0.6 + 0.4 * sin(TIME * 6.0)));
	col = mix(col, wing, blind);
	a = max(a, blind * (0.85 + 0.15 * smoothstep(0.2, 0.9, r)));
	COLOR = vec4(col, clamp(a, 0.0, 1.0));
}

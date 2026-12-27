// Kształt uprawy w nowym wyglądzie: zwisanie z pragnienia i pazury Snappera. Wspólny dla farm_crop.gdshader i obwódki,
// żeby obwódka leżała na roślinie. Parametry egzemplarza muszą mieć w obu shaderach tę samą kolejność, dlatego są tutaj.
instance uniform float ripe = 0.0;
instance uniform float phase = 0.0;
instance uniform float golden = 0.0;
instance uniform float glowing = 0.0;
instance uniform float dry = 0.0;        // spragniona: zwisa i blednie
instance uniform float claw_open = 0.0;  // rozchylenie pazurów w radianach, 0 = zamknięta klatka
instance uniform float heat = 0.0;       // Boomshroom: 0 spokój, 1 tuż przed wybuchem (szkic)

const vec2 CLAW_HINGE = vec2(0.09, -0.02);  // zawias pazura: odległość od osi i wysokość

void crop_shape(inout vec3 v, inout vec3 n, vec2 claw, float time) {
	v.x += dry * v.y * v.y * 0.75;
	v.y *= 1.0 - 0.22 * dry * smoothstep(0.0, 0.4, v.y);
	if (claw.y > 1.5) {
		// Płat kapelusza Boomshrooma: zawias przy brzegu, czubek odchyla się na zewnątrz.
		vec3 dir = vec3(cos(claw.x), 0.0, sin(claw.x));
		float angle = 0.13 + 0.6 * heat * heat + 0.06 * heat;
		float c = cos(angle);
		float s = sin(angle);
		vec2 q = vec2(dot(v, dir), v.y) - vec2(0.44, 0.06);
		v += dir * (q.x * c + q.y * s - q.x) + vec3(0.0, q.y * c - q.x * s - q.y, 0.0);
		vec2 m = vec2(dot(n, dir), n.y);
		n += dir * (m.x * c + m.y * s - m.x) + vec3(0.0, m.y * c - m.x * s - m.y, 0.0);
	} else if (claw.y < -0.5) {
		v *= 1.0 + 0.16 * heat;
	} else if (claw.y > 0.5) {
		vec3 dir = vec3(cos(claw.x), 0.0, sin(claw.x));
		float angle = claw_open + (claw_open > 0.1 ? sin(time * 2.4 + claw.x + phase * 6.2832) * 0.06 : 0.0);
		float c = cos(angle);
		float s = sin(angle);
		vec2 q = vec2(dot(v, dir), v.y) - CLAW_HINGE;
		vec3 side = v - dir * (q.x + CLAW_HINGE.x) - vec3(0.0, v.y, 0.0);
		v = side + dir * (CLAW_HINGE.x + q.x * c - q.y * s) + vec3(0.0, CLAW_HINGE.y + q.x * s + q.y * c, 0.0);
		vec2 m = vec2(dot(n, dir), n.y);
		n = n - dir * m.x - vec3(0.0, m.y, 0.0) + dir * (m.x * c - m.y * s) + vec3(0.0, m.x * s + m.y * c, 0.0);
	}
}

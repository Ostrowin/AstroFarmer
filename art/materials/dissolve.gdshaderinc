// Rozpad ciała (HitFx.dissolve): próg szumu wycina piksele, zaczynając od miejsca ostatniego trafienia, a pas przy
// progu świeci. HitFx dokleja to do kodu shadera stworzenia, więc ciało do końca ma własne kolory i rysunek.
uniform float dissolve_k = 0.0;            // 0 = całe ciało, 1 = nic
uniform vec3 dissolve_from = vec3(0.0);    // świat: skąd zaczyna się rozpad
uniform float dissolve_size = 1.0;         // odległość do najdalszego punktu ciała (m)
uniform float dissolve_grain = 5.0;        // szczegółowość szumu (1/m)
uniform float dissolve_facets = 0.0;       // 0 = strzępki (zarodniki), 1 = kanciaste odłamki (kryształ)
uniform float dissolve_glow = 1.5;         // siła świecenia brzegu
uniform vec3 dissolve_color : source_color = vec3(0.6, 1.0, 0.4);

float dissolve_hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float dissolve_soft(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(dissolve_hash(i), dissolve_hash(i + vec3(1, 0, 0)), f.x), mix(dissolve_hash(i + vec3(0, 1, 0)), dissolve_hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(dissolve_hash(i + vec3(0, 0, 1)), dissolve_hash(i + vec3(1, 0, 1)), f.x), mix(dissolve_hash(i + vec3(0, 1, 1)), dissolve_hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// Próg (0..1), przy którym ten punkt znika.
float dissolve_threshold(vec3 world) {
	float near = clamp(distance(world, dissolve_from) / dissolve_size, 0.0, 1.0);
	vec3 q = world * dissolve_grain;
	float soft = dissolve_soft(q) * 0.65 + dissolve_soft(q * 2.7 + 7.0) * 0.35;
	// Odłamki: stały próg w ukośnych komórkach.
	vec3 r = vec3(q.x + q.y * 0.6, q.y - q.z * 0.5, q.z + q.x * 0.4);
	float shard = dissolve_hash(floor(r)) * 0.8 + dissolve_soft(q * 2.0) * 0.2;
	return mix(near, mix(soft, shard, dissolve_facets), 0.5);
}

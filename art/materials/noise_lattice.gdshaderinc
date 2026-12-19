// Szum wartości 3D jak noise3() z common.gdshaderinc, ale z tekstury: losowe wartości w kratce 64³ (NoiseLattice),
// a mieszanie ośmiu narożników robi filtr karty. Jeden odczyt zamiast ośmiu haszy z sin(); wzór powtarza się co 64 kratki.
uniform sampler3D lattice_tex : repeat_enable, filter_linear;

float lattice3(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	return textureLod(lattice_tex, (i + f * f * (3.0 - 2.0 * f) + 0.5) / 64.0, 0.0).r;
}

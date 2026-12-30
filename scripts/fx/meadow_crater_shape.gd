extends RefCounted
## Kształt wału krateru: wspólny dla siatki (tools/meadow_models/crater.gd) i trawy (MeadowCrater). Środek w zerze, wejście od +Z.


## Nieregularność koła w kierunku `a` (radiany, atan2(z, x)).
static func edge(a: float) -> float:
	return 1.0 + 0.13 * sin(a * 3.0 + 0.8) + 0.08 * sin(a * 7.0 + 2.0)


## 1 w środku wejścia, 0 poza nim.
static func opening(a: float) -> float:
	return exp(-pow(angle_difference(a, PI * 0.5 + 0.16) / 0.36, 2.0))


## Wysokość wału w punkcie (metry nad łąką).
static func height(x: float, z: float) -> float:
	var a := atan2(z, x)
	var d := Vector2(x, z).length() / edge(a)
	return (2.5 + 0.6 * sin(a * 5.0 + 1.0) + 2.0 * pow(maxf(-sin(a + 0.25), 0.0), 1.5)) * exp(-pow((d - 12.5) / (2.1 if d < 12.5 else 3.6), 2.0)) * (1.0 - 0.96 * opening(a))

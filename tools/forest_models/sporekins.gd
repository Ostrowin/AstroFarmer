extends "res://scripts/fx/forest_flora.gd"
## SZKIC (arkusz 9 lasu): trzy propozycje nowego Sporekina. Gra go nie używa.
## Mały (1,1-1,3 m), tchórzliwy, sympatyczny, obcy; ciepłe kolory, żeby odróżniał się od fioletowych wrogów i turkusowych roślin.
##   hum   - bez twarzy: ciało jak miech, zamiast głowy trąba, którą śpiewa,
##   peek  - płaszcz z grubych płatów; widać tylko oczy, ze strachu zamyka się w kroplę,
##   pipes - beczułka na trzech nogach, jedno oko, na plecach piszczałki, które gwiżdżą.
## Poza: sing 0..1, fear 0..1, step -1..1 (faza kroku). Przód patrzy w +Z.

const WHO := ["hum", "peek", "pipes"]
const POSES := {
	"calm": {"sing": 0.0, "fear": 0.0, "step": 0.0},
	"sing": {"sing": 1.0, "fear": 0.0, "step": 0.0},
	"fear": {"sing": 0.0, "fear": 1.0, "step": 0.0},
	"walk": {"sing": 0.15, "fear": 0.0, "step": 1.0},
}
# Kolory wierzchołków są liniowe.
const CREAM := Color(0.95, 0.62, 0.36)
const CREAM_DEEP := Color(0.5, 0.2, 0.12)
const RUST := Color(0.95, 0.24, 0.08)
const RUST_DEEP := Color(0.26, 0.05, 0.05)
const CLOTH := Color(0.09, 0.34, 0.36)
const CLOTH_DEEP := Color(0.03, 0.1, 0.16)
const GOLD := Color(0.98, 0.55, 0.1)
const GOLD_DEEP := Color(0.5, 0.17, 0.05)
const HONEY := Color(1.0, 0.5, 0.2)
const HONEY_DEEP := Color(0.45, 0.15, 0.1)
# Hum: jasny, kremowoliliowy, z przygaszonym różem w trąbie; bursztyn należy do półek, a rdza zlewała się z uprawami.
const LILAC := Color(1.35, 1.02, 0.86)
const LILAC_DEEP := Color(0.5, 0.27, 0.4)
const PALE := Color(1.4, 1.1, 0.9)
const PALE_DEEP := Color(0.6, 0.36, 0.45)
const ROSE := Color("e8a4b4")
const ROSE_DEEP := Color("7c3a58")
const INK := Color(0.012, 0.008, 0.02)
const WARM := Color("ffd890")
const WARM_DEEP := Color("e07838")

static var _made := {}


static func figure(who: String, pose: String) -> ArrayMesh:
	var key := who + "/" + pose
	if not _made.has(key):
		var g = new()
		g._rng.seed = Seeds.derive(9, who)
		g.call("_" + who, POSES[pose])
		var m: ArrayMesh = g._commit("sporekin")
		for i in m.get_surface_count():
			var glow: bool = (m.surface_get_material(i) as ShaderMaterial).shader == GLOW
			var mat := ShaderMaterial.new()
			mat.shader = GLOW if glow else PAINT
			if glow:
				mat.set_shader_parameter("wave", 0.0)
				mat.set_shader_parameter("bright", ROSE if who == "hum" else WARM)
				mat.set_shader_parameter("deep", ROSE_DEEP if who == "hum" else WARM_DEEP)
				mat.set_shader_parameter("glow", 0.6 if who == "hum" else 1.1)
			else:
				mat.set_shader_parameter("paint_size", 0.7)
				mat.set_shader_parameter("paint", 0.25)
				mat.set_shader_parameter("land", 0.08)
			m.surface_set_material(i, mat)
		_made[key] = m
	return _made[key]


# --- Klocki ------------------------------------------------------------------------------------------------

## Bryła obrotowa wokół osi z punktów: [promień, światło 0..1] na każdym kroku; kolor od `low` do `high`.
func _body(points: Array, radius: Callable, low: Color, high: Color, sides := 24, rows := 22, squash := 1.0) -> void:
	var line: Array = []
	for i in rows:
		var f := i / float(rows - 1) * (points.size() - 1)
		var k := mini(int(f), points.size() - 2)
		line.append((points[k] as Vector3).cubic_interpolate(points[k + 1], points[maxi(k - 1, 0)], points[mini(k + 2, points.size() - 1)], f - k))
	var frames := []
	var side := Vector3.RIGHT
	for i in rows:
		var d := ((line[mini(i + 1, rows - 1)] as Vector3) - (line[maxi(i - 1, 0)] as Vector3)).normalized()
		side = (side - d * side.dot(d)).normalized()
		frames.append([side, side.cross(d).normalized()])
	_grid("paint", rows + 2, sides, func(i: int, u: float) -> Array:
		var k := rows - 1 - clampi(i - 1, 0, rows - 1)
		var t := k / float(rows - 1)
		var a := u * TAU
		var q: Array = radius.call(t, a)
		var r: float = q[0] if i > 0 and i <= rows else 0.0
		var c := low.lerp(high, clampf(q[1], 0.0, 1.0))
		c.a = lerpf(0.55, 1.0, clampf(q[1] + 0.2, 0.0, 1.0))
		return [(line[k] as Vector3) + (frames[k][0] as Vector3) * cos(a) * r + (frames[k][1] as Vector3) * sin(a) * r * squash, c, Vector2.ZERO])


## Kończyna z obłą dłonią albo stopą na końcu.
func _limb(points: Array, thick: float, end: Vector3, low: Color, high: Color) -> void:
	_tube("paint", points, [thick * 1.25, thick, thick * 0.85] if points.size() == 3 else [thick * 1.2, thick], 9, low, high, 5)
	_blob("paint", points[-1], end, 8, 12, 0.03, low, high)


func _eye(at: Vector3, r: float, open: float, look := Vector3(0, 0, 1)) -> void:
	_blob("paint", at, Vector3(r, r * open, r * 0.55), 11, 16, 0.0, INK, INK * 2.0)
	_blob("glow", at + look * r * 0.5 + Vector3(-r * 0.3, r * 0.38 * open, 0), Vector3(r * 0.27, r * 0.27 * minf(open + 0.3, 1.0), r * 0.14), 7, 9, 0.0, Color.WHITE, Color.WHITE)


# --- Propozycja 1: Hum -------------------------------------------------------------------------------------

func _hum(p: Dictionary) -> void:
	var sing: float = p["sing"]
	var fear: float = p["fear"]
	var step: float = p["step"]
	var low := 0.2 - 0.07 * fear
	var high := 0.78 + 0.1 * sing - 0.26 * fear
	var lean := 0.07 * absf(step)
	# Miech: gruszka z sześciu fałd, przy śpiewie napęcznieje, ze strachu składa się w harmonijkę.
	_body([Vector3(0, low - 0.08, 0), Vector3(0, lerpf(low, high, 0.35), 0), Vector3(0, high, lean), Vector3(0, high + 0.12, lean + 0.03)],
		func(t: float, a: float) -> Array:
			var fold := 0.5 + 0.5 * cos(t * TAU * 5.0)
			var r := lerpf(0.37 + 0.07 * sing + 0.05 * fear, 0.13, smoothstep(0.3, 0.98, t)) * smoothstep(-0.12, 0.16, t)
			return [r * (0.9 + 0.13 * fold) * (1.0 + 0.02 * sin(a * 3.0)), 0.2 + 0.75 * fold * (0.6 + 0.4 * t)], LILAC_DEEP, LILAC, 28, 36)
	# Trąba: szyja i kwiatowy kielich, w spoczynku zwieszony, przy śpiewie wysoko, ze strachu wtulony w brzuch.
	var neck := Vector3(0, high + 0.04, lean)
	var tip := neck + Vector3(0.05, 0.27, 0.25)  # w spokoju mała i nieśmiało zwieszona na bok
	var aim := Vector3(0.3, -0.5, 1.0)
	if sing > 0.5:
		tip = neck + Vector3(0, 0.44, 0.1)
		aim = Vector3(0.12, 0.95, 0.75)
	elif fear > 0.5:
		tip = neck + Vector3(0, 0.0, 0.42)
		aim = Vector3(0, -1.0, 0.15)
	aim = aim.normalized()
	var wide := 0.155 + 0.115 * sing - 0.02 * fear
	var mid := neck + Vector3(0, 0.27 - 0.03 * sing - 0.07 * fear, 0.05 + 0.1 * fear)
	_tube("paint", [neck - Vector3(0, 0.08, 0), mid, tip - aim * 0.07, tip - aim * 0.015], [0.125, 0.1, 0.095, 0.1], 14, LILAC, PALE_DEEP, 6)
	var x := Vector3.RIGHT
	var y := aim.cross(x).normalized()
	# Trąba jest krzywa: dolna warga długa i opadająca, trzy duże, nierówne fałdy, gruby wywinięty brzeg. Nie kwiat.
	var down := Vector3.DOWN
	var bell := func(q: float, u: float) -> Vector3:
		var a := u * TAU
		var out := x * cos(a) + y * sin(a)
		var lip := pow(0.5 + 0.5 * out.normalized().dot((down - aim * down.dot(aim)).normalized()), 1.5)
		var fold := sin(a * 3.0 + 0.7) * 0.6 + sin(a * 2.0 - 0.5) * 0.4
		var r := lerpf(0.1, wide, pow(q, 1.5)) * (1.0 + q * (0.24 * fold + 0.45 * lip - 0.1))
		return tip + aim * (0.27 * pow(q, 0.8) + 0.1 * q * fold - 0.1 * q * q * lip) + out * r + down * 0.1 * q * q * lip * (1.0 - fear)
	_blob("paint", tip + aim * 0.005, Vector3(0.1, 0.1, 0.1) - aim.abs() * 0.07, 9, 14, 0.0, Color(0.16, 0.03, 0.09), Color(0.16, 0.03, 0.09))  # głębia gardła
	# Jedna zamknięta bryła: zewnętrzna strona, gruby brzeg i powrót do środka.
	_grid("paint", 21, 34, func(i: int, u: float) -> Array:
		var a := u * TAU
		var out := x * cos(a) + y * sin(a)
		var at: Vector3
		var c := PALE
		if i < 9:
			var q := i / 8.0
			at = (bell.call(q, u) as Vector3) + out * 0.022
			c = PALE_DEEP.lerp(PALE, q)
		elif i < 14:  # brzeg wywinięty na zewnątrz
			var e := PI * (i - 8) / 6.0
			at = (bell.call(1.0, u) as Vector3) + out * (0.022 + 0.034 * sin(e)) + aim * 0.045 * (1.0 - cos(e)) * 0.5
		else:
			var q := 1.0 - (i - 14) / 6.0
			at = (bell.call(q, u) as Vector3) + aim * 0.02 * q
			c = PALE_DEEP.lerp(PALE, 0.4)
		return [at, c, Vector2.ZERO])
	_grid("glow", 8, 34, func(i: int, u: float) -> Array:  # różowe wnętrze
		var q := lerpf(0.0, 0.97, i / 7.0)
		return [(bell.call(q, u) as Vector3) + aim * (0.02 + 0.022 * q) - (x * cos(u * TAU) + y * sin(u * TAU)) * 0.01, Color.WHITE, Vector2(u * 3.0 + 0.5, lerpf(0.25 + 0.2 * sing, 0.85, q) * (1.0 - 0.45 * fear))], false)
	# Szalik z morskiego materiału, jedyna ozdoba.
	_grid("paint", 8, 24, func(i: int, u: float) -> Array:
		var a := u * TAU
		var e := TAU * i / 7.0
		var r := 0.17 + 0.055 * cos(e)
		return [neck + Vector3(cos(a) * r, -0.05 + 0.055 * sin(e) + 0.02 * sin(a * 2.0), sin(a) * r), CLOTH_DEEP.lerp(CLOTH, 0.6 + 0.4 * sin(a * 7.0)), Vector2.ZERO], false)
	_tube("paint", [neck + Vector3(-0.12, -0.05, -0.14), neck + Vector3(-0.2, -0.2, -0.24 - 0.1 * absf(step)), neck + Vector3(-0.2, -0.4 + 0.1 * absf(step), -0.3 - 0.16 * absf(step))], [0.05, 0.06, 0.03], 8, CLOTH, CLOTH_DEEP, 5)
	for s: float in [-1.0, 1.0]:
		var hip := Vector3(0.15 * s, low + 0.04, 0)
		_limb([hip, hip + Vector3(0.02 * s, -0.09, 0.05 * step * s), Vector3(0.17 * s, 0.05, 0.03 + 0.17 * step * s)], 0.062, Vector3(0.105, 0.055, 0.15), PALE_DEEP, PALE)
		var shoulder := Vector3(0.19 * s, lerpf(low, high, 0.72), lean + 0.02)
		var hand := Vector3(0.09 * s, lerpf(low, high, 0.42), 0.42)  # rączki nieśmiało złożone na brzuchu
		var elbow := Vector3(0.4 * s, lerpf(low, high, 0.42), 0.16)
		if sing > 0.5:
			hand = Vector3(0.62 * s, high + 0.12, 0.2)
			elbow = Vector3(0.48 * s, high - 0.2, 0.08)
		elif fear > 0.5:
			hand = Vector3(0.1 * s, high + 0.1, 0.36)
			elbow = Vector3(0.42 * s, high - 0.12, 0.22)
		elif absf(step) > 0.5:
			hand = Vector3(0.38 * s, lerpf(low, high, 0.42), -0.2 * step * s + 0.1)
		_limb([shoulder, elbow, hand], 0.042, Vector3(0.07, 0.075, 0.06), PALE_DEEP, PALE)


# --- Propozycja 2: Peek ------------------------------------------------------------------------------------

func _peek(p: Dictionary) -> void:
	var sing: float = p["sing"]
	var fear: float = p["fear"]
	var step: float = p["step"]
	var tall := 1.2 + 0.05 * sing - 0.36 * fear
	# Ciemne wnętrze, z którego patrzą oczy.
	_blob("paint", Vector3(0, tall * 0.5, -0.02), Vector3(0.24, tall * 0.44, 0.24), 14, 20, 0.0, Color(0.05, 0.02, 0.05), Color(0.12, 0.045, 0.08))
	# Jeden gruby płaszcz z kapturem i szparą z przodu. Pierwsza połowa obwodu to wierzch, druga wraca podszewką.
	var gap := func(t: float) -> float:
		var face := exp(-pow((t - 0.66) / 0.17, 2.0))
		return lerpf(0.12 + 0.62 * face + 0.75 * sing * (1.0 - t) * smoothstep(0.0, 0.25, t), 0.05 + 0.4 * face, fear)
	_grid("paint", 26, 72, func(i: int, u: float) -> Array:
		var t := 1.0 - i / 25.0
		var lining := u > 0.5
		var q := (1.0 - u) * 2.0 if lining else u * 2.0
		var open: float = gap.call(t)
		var a := PI * 0.5 + open + q * (TAU - 2.0 * open)
		var back := 0.5 - 0.5 * sin(a)
		var hem := 1.0 - smoothstep(0.0, 0.16, t)
		var shape := lerpf(0.4 + 0.05 * fear, 0.29, smoothstep(0.0, 0.55, t)) * sqrt(maxf(1.0 - pow(maxf(t - 0.55, 0.0) / 0.45, 2.4), 0.0)) + 0.015
		var fold := 0.035 * sin(a * 7.0) * (1.0 - smoothstep(0.0, 0.6, t))
		var rr := shape + fold + 0.16 * sing * absf(cos(a)) * sin(PI * minf(t * 1.6, 1.0)) - (0.035 if lining else 0.0)
		var y := 0.1 + tall * t + 0.03 * hem * sin(a * 7.0 + 1.0) - (0.02 if lining else 0.0)
		var at := Vector3(cos(a) * rr, y, sin(a) * rr - 0.09 * absf(step) * hem * back - 0.05 * smoothstep(0.75, 1.0, t))
		# Tkanina: dwa szerokie pasy przy dole i jaśniejsza lamówka szpary.
		var band := maxf(smoothstep(0.05, 0.07, t) * smoothstep(0.17, 0.15, t), smoothstep(0.23, 0.25, t) * smoothstep(0.3, 0.28, t))
		var c := GOLD_DEEP.lerp(GOLD, 0.55 + 0.3 * sin(a * 7.0) * (1.0 - t) + 0.3 * t).lerp(CLOTH, band)
		c = c.lerp(CREAM, smoothstep(0.05, 0.0, minf(q, 1.0 - q)))
		if lining:
			c = RUST_DEEP.lerp(RUST, 0.8)
		return [at, c, Vector2.ZERO], false)
	for s: float in [-1.0, 1.0]:
		# Dwa miękkie, opadające rogi kaptura z ciepłymi światełkami; ze strachu przylegają, przy śpiewie sterczą.
		var root := Vector3(0.15 * s, 0.1 + tall * 0.9, -0.06)
		var top := root + Vector3(0.2 * s, 0.13 + 0.14 * sing - 0.1 * fear, -0.02)
		var end := root + Vector3(0.38 * s, -0.04 + 0.4 * sing - 0.16 * fear, 0.02)
		if fear > 0.5:
			end = root + Vector3(0.22 * s, -0.24, 0.03)
		_tube("paint", [root - Vector3(0.08 * s, 0.05, 0), top, end], [0.12, 0.095, 0.045], 12, GOLD_DEEP.lerp(GOLD, 0.6), GOLD, 7)
		_blob("glow", end + Vector3(0.01 * s, -0.05 + 0.07 * sing, 0), Vector3.ONE * 0.062, 9, 12, 0.0, Color.WHITE, Color.WHITE)
		# Oczy: wielkie, szeroko rozstawione, świecą z cienia. Ze strachu są jeszcze większe i patrzą w bok, przy śpiewie zamknięte.
		var eye := Vector3(0.093 * s, 0.1 + tall * 0.655, 0.225 + 0.01 * fear)
		if sing > 0.5:
			_tube("glow", [eye + Vector3(-0.06, -0.012, 0.02), eye + Vector3(0, 0.028, 0.035), eye + Vector3(0.06, -0.012, 0.02)], [0.012, 0.016, 0.012], 7, Color.WHITE, Color.WHITE, 5)
		else:
			_blob("glow", eye, Vector3(0.072, 0.088 + 0.008 * fear, 0.035), 10, 16, 0.0, Color.WHITE, Color.WHITE)
			_blob("paint", eye + Vector3(0.022 * fear, -0.01, 0.026), Vector3(0.036, 0.05, 0.018) * (1.0 - 0.35 * fear), 8, 12, 0.0, INK, INK)
		# Dłonie wystają ze szpary i trzymają brzegi płaszcza.
		var hand := Vector3((0.1 + 0.3 * sing) * s, 0.1 + tall * (0.36 + 0.08 * sing), 0.33 - 0.1 * sing)
		if fear > 0.5:
			hand = Vector3(0.075 * s, 0.1 + tall * 0.45, 0.35)
		_limb([Vector3(0.14 * s, 0.1 + tall * 0.42, 0.1), hand - Vector3(0, 0, 0.03)], 0.04, Vector3(0.062, 0.055, 0.055), CLOTH_DEEP, CLOTH)
		_limb([Vector3(0.1 * s, 0.22, 0), Vector3(0.11 * s, 0.055, 0.07 + 0.17 * step * s)], 0.055, Vector3(0.09, 0.055, 0.13), CLOTH_DEEP, CLOTH)
	if sing > 0.5:
		_blob("glow", Vector3(0, 0.1 + tall * 0.53, 0.225), Vector3(0.045, 0.06, 0.035), 9, 12, 0.0, Color.WHITE, Color.WHITE)


# --- Propozycja 3: Pipes -----------------------------------------------------------------------------------

func _pipes(p: Dictionary) -> void:
	var sing: float = p["sing"]
	var fear: float = p["fear"]
	var step: float = p["step"]
	var low := 0.3 - 0.17 * fear
	var high := low + 0.56 + 0.05 * sing - 0.08 * fear
	_body([Vector3(0, low - 0.06, 0), Vector3(0, lerpf(low, high, 0.5), 0.02), Vector3(0, high + 0.03, 0)],
		func(t: float, a: float) -> Array:
			var r := (0.31 + 0.05 * sing + 0.03 * fear) * pow(sin(PI * lerpf(0.1, 0.93, t)), 0.5)
			var belly := smoothstep(0.35, 0.9, sin(a)) * smoothstep(0.75, 0.35, t)
			return [r * (1.0 + 0.02 * sin(a * 4.0)), 0.4 + 0.4 * t + 0.45 * belly], HONEY_DEEP, HONEY, 26, 22)
	# Piszczałki: pięć grubych rur różnej długości, wachlarzem z pleców. Przy śpiewie prostują się i świecą, ze strachu kładą.
	var tall := [0.34, 0.56, 0.72, 0.5, 0.3]
	for n in 5:
		var spread := (n - 2) * 0.27
		var root := Vector3(sin(spread) * 0.23, high - 0.12, -0.13)
		var up := Vector3(sin(spread) * (0.9 + 0.35 * sing), 1.0, -0.35 + 0.2 * sing).normalized()
		if fear > 0.5:
			up = Vector3(sin(spread) * 1.1, 0.12, -1.0).normalized()
		var long: float = tall[n] * (1.0 + 0.12 * sing - 0.2 * fear)
		var r: float = 0.062 + 0.012 * (2 - absi(n - 2))
		var top := root + up * long
		var bend := root + up * long * 0.5 + Vector3(0, 0, -0.05)
		_tube("paint", [root - up * 0.08, bend, top], [r * 1.15, r * 0.95, r * 1.05], 12, HONEY_DEEP, CREAM, 6)
		var x := up.cross(Vector3.BACK).normalized()
		var z := x.cross(up).normalized()
		_grid("paint", 7, 16, func(i: int, u: float) -> Array:  # gruby kołnierz wylotu
			var e := TAU * i / 6.0
			var a := u * TAU
			return [top + (x * cos(a) + z * sin(a)) * (r * 1.12 + r * 0.3 * cos(e)) + up * r * 0.34 * sin(e), CREAM, Vector2.ZERO], false)
		_blob("glow", top + up * 0.012, Vector3(r, r * 0.45, r), 7, 12, 0.0, Color.WHITE, Color.WHITE)
	# Jedno wielkie oko z powieką i mały uśmiech.
	var face := Vector3(0, lerpf(low, high, 0.66), 0.27 + 0.05 * sing + 0.02 * fear)
	_blob("paint", face, Vector3(0.155, 0.15, 0.08), 12, 20, 0.0, Color(0.9, 0.8, 0.62), Color(1.0, 0.92, 0.78))
	var look := Vector3(0, 0, 0) if fear < 0.5 else Vector3(0.05, 0.02, 0)
	_eye(face + Vector3(0, -0.012, 0.055) + look, 0.092 if fear < 0.5 else 0.052, 1.0)
	var lid := 0.24 + 0.46 * sing + 0.03 * fear
	_grid("paint", 9, 18, func(i: int, u: float) -> Array:  # powieka: czasza opuszczona na oko
		var e := PI * lid * i / 8.0
		var a := u * TAU
		return [face + Vector3(sin(e) * cos(a) * 0.168, cos(e) * 0.163, sin(e) * sin(a) * 0.098 + 0.004), HONEY_DEEP.lerp(HONEY, 0.9), Vector2.ZERO], false)
	var smile := []
	for k in 5:
		var q := (k - 2) / 2.0
		smile.append(Vector3(q * 0.105, face.y - 0.225 + 0.042 * q * q * (1.0 if fear < 0.5 else -1.0), face.z + 0.035 - 0.02 * q * q))
	if sing > 0.5:
		_blob("paint", Vector3(0, face.y - 0.225, face.z + 0.03), Vector3(0.05, 0.055, 0.03), 9, 12, 0.0, INK, INK)
	else:
		_tube("paint", smile, [0.01, 0.015, 0.017, 0.015, 0.01], 6, INK, INK, 3)
	# Trzy grube nogi i dwie krótkie łapki; pas z morskiego materiału.
	for n in 3:
		var a := PI * 0.5 + n * TAU / 3.0 + PI / 3.0
		var out := Vector3(cos(a), 0, sin(a))
		var stride := sin(n * TAU / 3.0 + 0.6) * 0.15 * step
		_limb([Vector3(0, low + 0.02, 0) + out * 0.17, out * 0.25 + Vector3(0, low * 0.5 + 0.03, stride * 0.5), out * 0.25 + Vector3(0, 0.05 + maxf(stride, 0.0) * 0.4, stride)], 0.066, Vector3(0.09, 0.06, 0.1), HONEY_DEEP, HONEY)
	for s: float in [-1.0, 1.0]:
		var shoulder := Vector3(0.29 * s, lerpf(low, high, 0.5), 0.05)
		var hand := shoulder + Vector3(0.12 * s, -0.14, 0.13)
		if sing > 0.5:
			hand = shoulder + Vector3(0.24 * s, 0.16, 0.1)
		elif fear > 0.5:
			hand = Vector3(0.12 * s, face.y - 0.1, face.z + 0.1)
		_limb([shoulder, (shoulder + hand) * 0.5 + Vector3(0.06 * s, 0, 0), hand], 0.04, Vector3(0.058, 0.058, 0.055), HONEY_DEEP, HONEY)
	var belt := lerpf(low, high, 0.2)
	_grid("paint", 8, 28, func(i: int, u: float) -> Array:
		var a := u * TAU
		var e := TAU * i / 7.0
		var r := (0.31 + 0.05 * sing + 0.03 * fear) * 0.9 + 0.028 * cos(e)
		return [Vector3(cos(a) * r, belt + 0.06 * sin(e) + 0.015 * sin(a * 3.0), sin(a) * r), CLOTH_DEEP.lerp(CLOTH, 0.55 + 0.45 * sin(a * 9.0)), Vector2.ZERO], false)

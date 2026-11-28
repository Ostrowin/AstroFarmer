class_name PixelSprout
extends RefCounted
## Pikselowa roślinka ekranu wczytywania (szkic: art/source/sketches/loading_*.png, zaakceptowany 2026-11-28).
## Klatka liczona kodem z postępu wzrostu g (0..1) i fazy kołysania (-1..1):
## nasionko -> kiełek z łupinką -> liścienie -> liście -> pąk -> świecący pąk -> kwiat.
## Pod spodem unosząca się grudka ziemi z kryształkami, trawkami i korzonkami.
## render() zwraca dwa obrazy W x H: kolor i poświatę (rysowaną addytywnie);
## na ekranie skaluje się je o całkowitą wielokrotność bez filtrowania.

const W := 44
const H := 64
## Siatka z ramką z pustych pikseli: sąsiedzi bez sprawdzania granic.
const PW := W + 2
const PH := H + 2
const CX := 22.0
const SOIL_TOP := 45  # y wierzchołka kopczyka (ostatni piksel ziemi)
const STEM_MAX := 34.0

enum { EMPTY, SOIL, ROCK, STEM, LEAF, VEIN, BUD, PETAL, PETAL_IN, CORE, SEED, GLINT, TIP, SPECK, GRASS, ROOT, COUNT }

## Materiał -> [ciemny, średni, jasny].
const PALETTE := {
	SOIL: ["2e1c38", "4a2c52", "6e4672"],
	ROCK: ["2c2644", "463d66", "6c6196"],
	STEM: ["2b7a76", "4cbca0", "92eac8"],
	LEAF: ["286a7e", "44a99e", "8ce4c6"],
	VEIN: ["8ce4c6", "b8f6dc", "dbfff0"],
	BUD: ["5f46a6", "9a74dc", "d2b4ff"],
	PETAL: ["ad4f9c", "ea88c9", "ffc8eb"],
	PETAL_IN: ["7a3a8c", "b25cae", "d784c6"],
	CORE: ["62cfe8", "b4f9ff", "fffbe0"],
	SEED: ["6e4630", "b07a4c", "e8b47e"],
	GLINT: ["9ff6ff", "d6fdff", "ffffff"],
	TIP: ["70eedd", "b0fff2", "e6fffb"],
	SPECK: ["58cfd0", "8cf0e2", "cafff6"],
	GRASS: ["245e6e", "3a8f8c", "6cc9b0"],
	ROOT: ["2a1a30", "4a3050", "5a3c5e"],
}
## Materiał -> [kolor poświaty, siła, promień w pikselach].
const GLOW := {
	CORE: ["9ff6ff", 0.55, 3.0],
	GLINT: ["9ff6ff", 0.6, 2.2],
	TIP: ["7ff5e6", 0.65, 2.2],
	SPECK: ["8cf0e2", 0.55, 2.0],
	BUD: ["c79af0", 0.22, 2.4],
}
const LEAVES := [[14, -1, 10.0, 3.0, 26.0], [18, 1, 10.0, 3.0, 30.0], [23, -1, 9.0, 2.7, 34.0], [27, 1, 8.0, 2.4, 38.0], [31, -1, 6.0, 2.0, 44.0]]

static var _pal := PackedByteArray()      # (materiał * 3 + ton) * 4 -> RGBA
static var _outline := PackedByteArray()  # materiał * 4 -> RGBA obwódki
static var _group := PackedByteArray()    # materiał -> grupa cieniowania
static var _glow_rgb := PackedFloat32Array()
static var _kernels := {}                 # materiał -> [PackedInt32Array przesunięć, PackedFloat32Array wag]

var _m := PackedByteArray()
var _acc := PackedFloat32Array()
var _sway := 0.0
var _bud := 0.0


static func _static_init() -> void:
	_pal.resize(COUNT * 3 * 4)
	_outline.resize(COUNT * 4)
	_group.resize(COUNT)
	_glow_rgb.resize(COUNT * 3)
	for m in COUNT:
		_group[m] = m
	_group[VEIN] = LEAF
	_group[TIP] = LEAF
	_group[PETAL_IN] = PETAL
	_group[GLINT] = SEED
	_group[SPECK] = ROCK
	for m: int in PALETTE:
		for tone in 3:
			_put_rgba(_pal, (m * 3 + tone) * 4, Color(PALETTE[m][tone]))
	for m in range(1, COUNT):
		var g: int = PETAL if _group[m] == CORE else _group[m]
		_put_rgba(_outline, m * 4, Color(PALETTE[g][0]).darkened(0.55))
	for m: int in GLOW:
		var spec: Array = GLOW[m]
		var c := Color(spec[0])
		_glow_rgb[m * 3] = c.r
		_glow_rgb[m * 3 + 1] = c.g
		_glow_rgb[m * 3 + 2] = c.b
		var r: float = spec[2]
		var ri := ceili(r)
		var offsets := PackedInt32Array()
		var weights := PackedFloat32Array()
		for oy in range(-ri, ri + 1):
			for ox in range(-ri, ri + 1):
				var d := Vector2(ox, oy).length()
				if d <= r:
					offsets.append(ox)
					offsets.append(oy)
					weights.append(float(spec[1]) * pow(1.0 - d / r, 2.0) * 0.45)
		_kernels[m] = [offsets, weights]


static func _put_rgba(bytes: PackedByteArray, at: int, c: Color) -> void:
	bytes[at] = c.r8
	bytes[at + 1] = c.g8
	bytes[at + 2] = c.b8
	bytes[at + 3] = c.a8


## {"color": Image, "glow": Image} dla wzrostu `g` i kołysania `sway`.
func render(g: float, sway := 0.0) -> Dictionary:
	_m.resize(PW * PH)
	_m.fill(EMPTY)
	_sway = sway
	_bud = 0.0
	g = clampf(g, 0.0, 1.0)
	_island()
	_tufts()
	var length := _length(g)
	if g < 0.30:
		_seed(g)
	if length > 0.0:
		_stem(length, g)
	if g >= 0.18:
		_cotyledons(length, g)
	_leaves(length)
	if g >= 0.66:
		_flower(length, g)
	return {"color": _shade(), "glow": _glow()}


# --- kształty -----------------------------------------------------------------

func _length(g: float) -> float:
	if g < 0.08:
		return 0.0
	if g < 0.18:
		return lerpf(0.0, 5.0, (g - 0.08) / 0.10)
	if g < 0.30:
		return lerpf(5.0, 10.0, (g - 0.18) / 0.12)
	if g < 0.70:
		return lerpf(10.0, STEM_MAX - 2.0, smoothstep(0.0, 1.0, (g - 0.30) / 0.40))
	return STEM_MAX - 2.0 + 2.0 * clampf((g - 0.70) / 0.14, 0.0, 1.0)


func _stem_x(t: float) -> float:
	var curve := 1.3 * sin(t * 0.17 + 0.3) * minf(1.0, t / 12.0)
	return CX + curve + _sway * 2.2 * pow(t / STEM_MAX, 1.6)


func _island() -> void:
	for x in W:
		var dx := (x + 0.5 - CX) / 13.5
		if absf(dx) > 1.0:
			continue
		var top := 48 - roundi(2.6 * sqrt(1.0 - dx * dx))
		var bottom := 49 + roundi(11.0 * (1.0 - pow(absf(dx), 1.3))) - int(_hash(x) * 2.0)
		for y in range(top, mini(bottom, H - 1) + 1):
			_put(x, y, SOIL if y <= top + 2 + int(_hash(x + 7) * 1.6) else ROCK)
	# korzonki zwisające spod grudki (jeden ze świecącym końcem)
	for r: Vector3i in [Vector3i(17, 3, 0), Vector3i(25, 4, 1), Vector3i(29, 2, 0)]:
		var y := H - 1
		while y > 0 and _get_m(r.x, y) == EMPTY:
			y -= 1
		for i in r.y:
			_put(r.x + (1 if i == r.y - 1 and r.x % 2 == 1 else 0), y + 1 + i, ROOT)
		if r.z == 1:
			_put(r.x + 1, y + r.y + 1, SPECK)
	for p: Vector2i in [Vector2i(14, 52), Vector2i(27, 55), Vector2i(21, 58), Vector2i(31, 51), Vector2i(17, 49)]:
		if _get_m(p.x, p.y) != EMPTY:
			_put(p.x, p.y, SPECK)


## Kępki trawy na brzegach grudki; czubki chwieją się z kołysaniem.
func _tufts() -> void:
	var lean := 0 if absf(_sway) < 0.4 else int(signf(_sway))
	for t: Vector3i in [Vector3i(11, 3, -1), Vector3i(12, 2, 1), Vector3i(31, 2, -1), Vector3i(32, 3, 1), Vector3i(33, 2, 1)]:
		var y := 0
		while y < H and _get_m(t.x, y) == EMPTY:
			y += 1
		for i in t.y:
			var top := i == t.y - 1
			_put(t.x + (lean if top else 0) + (t.z if top and t.y == 3 else 0), y - 1 - i, GRASS)


func _seed(g: float) -> void:
	var y := SOIL_TOP
	var cx := int(CX)
	if g < 0.08:
		for p: Vector2i in [Vector2i(-1, -3), Vector2i(0, -3), Vector2i(-2, -2), Vector2i(-1, -2), Vector2i(0, -2), Vector2i(1, -2), Vector2i(-2, -1), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(0, 0)]:
			_put(cx + p.x, y + p.y, SEED)
		_put(cx - 1, y - 2, GLINT)
		return
	# pęknięte nasionko: dwie łupinki odsuwają się na boki
	var spread := 1 + int(clampf((g - 0.08) / 0.10, 0.0, 1.0) * 1.5)
	for side: int in [-1, 1]:
		var x0 := cx + (side * spread) - (1 if side < 0 else 0)
		_put(x0, y - 1, SEED)
		_put(x0 + side, y, SEED)
		if g < 0.22:
			_put(x0, y - 2, SEED)


func _stem(length: float, g: float) -> void:
	var thick := length > 12.0
	var n := int(length)
	for t in n + 1:
		var x := _stem_x(t)
		var y := SOIL_TOP - t
		if thick and t < n - 4:
			_put(floori(x - 0.5), y, STEM)
			_put(floori(x - 0.5) + 1, y, STEM)
		else:
			_put(floori(x), y, STEM)
	# hak: świeży kiełek wychodzi zgięty i niesie na czubku łupinkę
	if g < 0.18 and n >= 2:
		var tx := floori(_stem_x(n))
		_put(tx + 1, SOIL_TOP - n - 1, STEM)
		_put(tx + 2, SOIL_TOP - n, STEM)
		_put(tx + 2, SOIL_TOP - n + 1, SEED)
		_put(tx + 3, SOIL_TOP - n + 1, SEED)


func _cotyledons(length: float, g: float) -> void:
	var t := minf(length, 9.0)
	var grow := clampf((g - 0.18) / 0.10, 0.0, 1.0)
	var age := clampf((g - 0.55) / 0.3, 0.0, 1.0)
	var base := Vector2(_stem_x(t), SOIL_TOP - t + 0.5)
	for side: int in [-1, 1]:
		_leaf(base + Vector2(side * 0.6, 0), side, 22.0 - 30.0 * age, 1.6 + 3.0 * grow - 0.8 * age, 0.9 + 0.9 * grow, false)


func _leaves(length: float) -> void:
	for i in LEAVES.size():
		var s: Array = LEAVES[i]
		var node: float = s[0]
		var k := clampf((length - node - 1.5) / 7.0, 0.0, 1.0)
		if k <= 0.0:
			continue
		k = k * k * (3.0 - 2.0 * k)
		var side: int = s[1]
		var base := Vector2(_stem_x(node) + side * 0.8, SOIL_TOP - node + 0.5)
		var angle: float = s[4] + _sway * 5.0 * side * (1.0 if i % 2 == 0 else -0.6)
		_leaf(base, side, angle, 1.5 + (s[2] - 1.5) * k, 0.8 + (s[3] - 0.8) * k, k > 0.95)


## Liść jak kropla: oś pod kątem `angle` stopni nad poziomem, lekko opadająca, z nerwem.
func _leaf(base: Vector2, side: int, angle: float, length: float, width: float, tip: bool) -> void:
	var a := deg_to_rad(angle)
	var d := Vector2(cos(a) * side, -sin(a))
	var nrm := Vector2(-d.y, d.x)
	var r := int(ceil(length + width)) + 1
	for y in range(int(base.y) - r, int(base.y) + r + 1):
		for x in range(int(base.x) - r, int(base.x) + r + 1):
			var rel := Vector2(x + 0.5, y + 0.5) - base
			var u := rel.dot(d)
			if u < 0.0 or u > length:
				continue
			var v := rel.dot(nrm) - 0.10 * u * u / maxf(length, 1.0) * side
			var w := width * pow(sin(PI * clampf(u / length, 0.0, 1.0)), 0.7)
			if u < 1.0:
				w = maxf(w, 0.55)
			if absf(v) <= w:
				var vein := length > 4.0 and absf(v) < 0.5 and u > 1.0 and u < length * 0.8
				_put(x, y, VEIN if vein else LEAF)
	if tip:
		var p := base + d * (length - 0.6)
		_put(floori(p.x), floori(p.y), TIP)


func _flower(length: float, g: float) -> void:
	var tip := Vector2(_stem_x(length), SOIL_TOP - length)
	_bud = clampf((g - 0.70) / 0.14, 0.0, 1.0)
	var open := clampf((g - 0.84) / 0.16, 0.0, 1.0)
	# działki kielicha
	for side: int in [-1, 1]:
		_leaf(tip + Vector2(0, 0.5), side, 55.0 + 15.0 * open, 1.6 + 1.6 * _bud, 0.9, false)
	if open <= 0.0:
		var rx := 1.1 + 1.6 * _bud
		var ry := 1.5 + 2.5 * _bud
		var c := tip + Vector2(0, -ry + 0.4)
		_ellipse(c, rx, ry, BUD if _bud > 0.35 else LEAF)
		if _bud > 0.6:
			_put(floori(c.x), floori(c.y - ry * 0.3), CORE)
		return
	var center := tip + Vector2(0, -3.0 - 1.6 * open)
	var spread := lerpf(16.0, 72.0, open)
	for i in 5:
		var ang := deg_to_rad(-90.0 + (i - 2) * spread + _sway * 4.0)
		_petal(center, Vector2(cos(ang), sin(ang)), 3.0 + 4.6 * open, 1.4 + 1.3 * open)
	_ellipse(center, 0.9 + 1.1 * open, 0.9 + 1.1 * open, CORE)


func _petal(base: Vector2, d: Vector2, length: float, width: float) -> void:
	var nrm := Vector2(-d.y, d.x)
	var r := int(ceil(length + width)) + 1
	for y in range(int(base.y) - r, int(base.y) + r + 1):
		for x in range(int(base.x) - r, int(base.x) + r + 1):
			var rel := Vector2(x + 0.5, y + 0.5) - base
			var u := rel.dot(d)
			if u < 0.0 or u > length:
				continue
			var w := width * pow(sin(PI * clampf(u / length * 0.85 + 0.12, 0.0, 1.0)), 0.6)
			if absf(rel.dot(nrm)) <= w:
				_put(x, y, PETAL_IN if u < length * 0.32 else PETAL)


func _ellipse(c: Vector2, rx: float, ry: float, mat: int) -> void:
	for y in range(floori(c.y - ry) - 1, ceili(c.y + ry) + 1):
		for x in range(floori(c.x - rx) - 1, ceili(c.x + rx) + 1):
			var p := Vector2(x + 0.5, y + 0.5) - c
			if (p.x * p.x) / (rx * rx) + (p.y * p.y) / (ry * ry) <= 1.0:
				_put(x, y, mat)


# --- cieniowanie ----------------------------------------------------------------

## Światło z lewej u góry: jasny ton na górnych i lewych krawędziach, ciemny na dolnych i prawych,
## puste piksele przy kształcie dostają ciemną obwódkę w kolorze materiału.
func _shade() -> Image:
	var px := PackedByteArray()
	px.resize(W * H * 4)
	for y in H:
		var row := (y + 1) * PW + 1
		for x in W:
			var i := row + x
			var m := _m[i]
			var o := (y * W + x) * 4
			if m == EMPTY:
				var nb := _m[i - PW]
				if nb == EMPTY:
					nb = _m[i - 1]
				if nb == EMPTY:
					nb = _m[i + 1]
				if nb == EMPTY:
					nb = _m[i + PW]
				if nb != EMPTY:
					var c := nb * 4
					px[o] = _outline[c]
					px[o + 1] = _outline[c + 1]
					px[o + 2] = _outline[c + 2]
					px[o + 3] = 255
				continue
			var grp := _group[m]
			var tone := 1
			if m == VEIN or m == TIP or m == SPECK or m == GLINT:
				tone = 1
			elif grp == SOIL or grp == ROCK:
				tone = _ground_tone(x, y, _m[i - PW] == EMPTY, m)
			else:
				var up := _group[_m[i - PW]] == grp
				var left := _group[_m[i - 1]] == grp
				var right := _group[_m[i + 1]] == grp
				var down := _group[_m[i + PW]] == grp
				if not up or (not left and right):
					tone = 2
				elif (not right and left) or not down:
					tone = 0
			var p := (m * 3 + tone) * 4
			px[o] = _pal[p]
			px[o + 1] = _pal[p + 1]
			px[o + 2] = _pal[p + 2]
			px[o + 3] = 255
	return Image.create_from_data(W, H, false, Image.FORMAT_RGBA8, px)


func _ground_tone(x: int, y: int, open_above: bool, m: int) -> int:
	if open_above:
		return 2
	if m == ROCK:
		# spód grudki: jaśniej z lewej, ciemniej z prawej i u dołu (kratka na granicy)
		var shade := (x + 0.5 - CX) / 13.5 + (y - 50) / 9.0
		if shade > 0.55 or (shade > 0.3 and (x + y) % 2 == 0):
			return 0
		if shade < -0.55:
			return 2
		return 1
	return 0 if absf(x + 0.5 - CX) > 10.0 and (x + y) % 2 == 0 else 1


## Poświata świecących pikseli w pasmach (4 poziomy jasności zamiast gładkiego gradientu).
func _glow() -> Image:
	_acc.resize(W * H * 4)
	_acc.fill(0.0)
	for y in H:
		var row := (y + 1) * PW + 1
		for x in W:
			var m := _m[row + x]
			if not _kernels.has(m):
				continue
			var k := _bud if m == BUD else 1.0
			if k <= 0.0:
				continue
			var kernel: Array = _kernels[m]
			var offsets: PackedInt32Array = kernel[0]
			var weights: PackedFloat32Array = kernel[1]
			var cr := _glow_rgb[m * 3]
			var cg := _glow_rgb[m * 3 + 1]
			var cb := _glow_rgb[m * 3 + 2]
			for j in weights.size():
				var gx := x + offsets[j * 2]
				var gy := y + offsets[j * 2 + 1]
				if gx < 0 or gy < 0 or gx >= W or gy >= H:
					continue
				var a := weights[j] * k
				var i := (gy * W + gx) * 4
				_acc[i] += cr * a
				_acc[i + 1] += cg * a
				_acc[i + 2] += cb * a
				_acc[i + 3] += a
	var px := PackedByteArray()
	px.resize(W * H * 4)
	for i in range(0, W * H * 4, 4):
		var a := _acc[i + 3]
		if a <= 0.02:
			continue
		px[i] = mini(255, int(_acc[i] / a * 255.0))
		px[i + 1] = mini(255, int(_acc[i + 1] / a * 255.0))
		px[i + 2] = mini(255, int(_acc[i + 2] / a * 255.0))
		px[i + 3] = int(ceilf(minf(a, 1.0) * 4.0) * 63.75)
	return Image.create_from_data(W, H, false, Image.FORMAT_RGBA8, px)


# --- pomocnicze -----------------------------------------------------------------

func _get_m(x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= W or y >= H:
		return EMPTY
	return _m[(y + 1) * PW + x + 1]


func _put(x: int, y: int, m: int) -> void:
	if x < 0 or y < 0 or x >= W or y >= H:
		return
	_m[(y + 1) * PW + x + 1] = m


func _hash(i: int) -> float:
	return fposmod(sin(i * 12.9898 + 4.1) * 43758.5453, 1.0)

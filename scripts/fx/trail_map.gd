class_name TrailMap
extends Node
## Odciski stóp gracza dla shaderów (parametry globalne trail_tex / trail_rect, w shaderze `trail(xz)` i
## `trail_soft(xz)` z art/materials/common.gdshaderinc) i pozycja gracza do odginania roślin (player_pos, `player_push`).
##
## Każdy krok zostawia jeden odcisk: losowo pokrzywiony owal (nie podeszwa buta), na przemian po lewej i prawej stronie
## drogi, w nierównych odstępach. Po FADE_SECONDS znika. Odcisków jest najwyżej kilkadziesiąt, więc co klatkę rysujemy je
## od nowa w małym oknie SIZE × SIZE m, które jedzie za graczem (ok. 3 cm na piksel). Bez odcisków nic się nie rysuje.
## Tekstura: R = odcisk (dno 1, brzeg 0), G = szeroka miękka plama wokół stopy (przygnieciona trawa, strzępki grzybni);
## oba razy świeżość odcisku. Tworzy ją gracz (Player._ready).

const RES := 2048
const SIZE := 64.0
const FADE_SECONDS := 10.0
## Odstęp kroków (m): chód i bieg; każdy krok jest jeszcze losowo krótszy lub dłuższy (STEP_JITTER).
const STEP_WALK := 0.85
const STEP_RUN := 1.25
const STEP_JITTER := 0.18
## Odsunięcie stopy od osi drogi i połowa długości / szerokości owalu (m).
const FOOT_SIDE := 0.17
const HALF_LENGTH := 0.23
const HALF_WIDTH := 0.135
const SOFT_RADIUS := 0.5
## Dłuższy skok między klatkami = teleport, nie krok.
const MAX_SEGMENT := 3.0
const RIM := 18
## Krótsza utrata gruntu (nierówność, schodek) nie przerywa marszu ani nie liczy się jako lądowanie.
const AIR_GRACE := 0.2

## Jeden odcisk: środek i obrys (świat, XZ; punkty obrysu względem środka) i wiek w sekundach.
class Print:
	var center: Vector2
	var rim: PackedVector2Array
	var age := 0.0

var _vp: SubViewport
var _brush: Node2D
var _prints: Array[Print] = []
var _origin := Vector2.ZERO
var _last := Vector3.INF
var _side := 1.0
var _next_step := STEP_WALK
var _air := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_vp = SubViewport.new()
	_vp.name = "TrailViewport"
	_vp.size = Vector2i(RES, RES)
	_vp.disable_3d = true
	_vp.transparent_bg = true
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	_brush = Node2D.new()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_brush.material = add
	_brush.draw.connect(_draw_prints)
	_vp.add_child(_brush)
	ShaderGlobals.set_trail(_vp.get_texture(), Vector4.ZERO)


func _exit_tree() -> void:
	ShaderGlobals.set_trail(null, Vector4.ZERO)
	ShaderGlobals.set_player_pos(Vector3(0.0, -1000.0, 0.0))


func _process(delta: float) -> void:
	var target := get_parent() as Node3D
	if target == null:
		return
	var p := target.global_position
	ShaderGlobals.set_player_pos(p)
	for f in _prints:
		f.age += delta
	while not _prints.is_empty() and _prints[0].age >= FADE_SECONDS:
		_prints.pop_front()
	_walk(target, p, delta)

	if _prints.is_empty():
		_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		ShaderGlobals.set_trail(null, Vector4.ZERO)
		return
	# Okno przesuwa się o całe piksele, żeby brzegi odcisków nie drgały w marszu.
	_origin = window_origin(Vector2(p.x, p.z))
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	ShaderGlobals.set_trail(null, Vector4(_origin.x, _origin.y, SIZE, 0.0))
	_brush.queue_redraw()


## Stawia kolejne odciski: po przejściu losowego odstępu, a po lądowaniu obie stopy naraz.
func _walk(target: Node3D, p: Vector3, delta: float) -> void:
	var body := target as CharacterBody3D
	var grounded := body == null or body.is_on_floor()
	if target.get("vehicle") != null:
		_last = Vector3.INF
		_air = 0.0
		return
	if not grounded:
		_air += delta
		return
	var landed := _air > AIR_GRACE
	_air = 0.0
	if landed or _last == Vector3.INF or _last.distance_to(p) > MAX_SEGMENT:
		_last = p
		if landed:
			var visual := target.get_node_or_null("Visual") as Node3D
			var fwd := -(visual if visual else target).global_basis.z
			for i in 2:
				_add_print(p, Vector2(fwd.x, fwd.z).normalized())
		return
	var move := Vector2(p.x - _last.x, p.z - _last.z)
	if move.length() < _next_step:
		return
	_add_print(p, move.normalized())
	_last = p
	var step := STEP_RUN if target.get("sprinting") == true else STEP_WALK
	_next_step = step * _rng.randf_range(1.0 - STEP_JITTER, 1.0 + STEP_JITTER)


func _add_print(p: Vector3, forward: Vector2) -> void:
	_prints.append(make_print(_rng, Vector2(p.x, p.z), forward, _side))
	_side = -_side


## Losowo pokrzywiony owal: elipsa z falami na obrysie, wygięta w bok, szersza z jednego końca, skręcona i przesunięta.
static func make_print(rng: RandomNumberGenerator, pos: Vector2, forward: Vector2, side: float) -> Print:
	var out := Print.new()
	var right := Vector2(-forward.y, forward.x)
	out.center = pos + right * (FOOT_SIDE * side + rng.randf_range(-0.05, 0.05)) + forward * rng.randf_range(-0.08, 0.08)
	var axis := forward.rotated(side * 0.12 + rng.randf_range(-0.3, 0.3))
	var across := Vector2(-axis.y, axis.x)
	var half := Vector2(HALF_LENGTH * rng.randf_range(0.85, 1.15), HALF_WIDTH * rng.randf_range(0.85, 1.2))
	var bend := rng.randf_range(-0.07, 0.07)
	var taper := rng.randf_range(-0.28, 0.28)
	var phase := [rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU]
	for i in RIM:
		var a := TAU * i / RIM
		var wave := 1.0 + 0.1 * sin(a * 2.0 + phase[0]) + 0.09 * sin(a * 3.0 + phase[1]) + 0.06 * sin(a * 5.0 + phase[2])
		var along := cos(a) * wave
		var wide := sin(a) * wave * (1.0 + taper * along)
		out.rim.append(axis * (along * half.x) + across * (wide * half.y + bend * along * along))
	return out


## Świeżość odcisku: długo wyraźny, potem coraz szybciej gaśnie (1 -> 0 w FADE_SECONDS).
static func freshness(age: float) -> float:
	var t := clampf(age / FADE_SECONDS, 0.0, 1.0)
	return 1.0 - t * t


## Lewy górny róg okna wokół gracza, wyrównany do siatki pikseli mapy.
static func window_origin(xz: Vector2) -> Vector2:
	var px := SIZE / RES
	return ((xz - Vector2.ONE * SIZE * 0.5) / px).floor() * px


func _draw_prints() -> void:
	var k := RES / SIZE
	for f in _prints:
		var life := freshness(f.age)
		var c := (f.center - _origin) * k
		var soft := PackedVector2Array()
		var bottom := PackedVector2Array()
		var edge := PackedVector2Array()
		for i in RIM:
			soft.append(c + Vector2.from_angle(TAU * i / RIM) * SOFT_RADIUS * k)
			bottom.append(c + f.rim[i] * 0.72 * k)
			edge.append(c + f.rim[i] * 1.12 * k)
		_fan(c, soft, Color(0, life, 0), Color(0, 0, 0))
		_fan(c, bottom, Color(life, 0, 0), Color(life, 0, 0))
		_band(bottom, edge, Color(life, 0, 0), Color(0, 0, 0))


func _fan(c: Vector2, ring: PackedVector2Array, inside: Color, outside: Color) -> void:
	var points := PackedVector2Array([c])
	points.append_array(ring)
	var colors := PackedColorArray([inside])
	var indices := PackedInt32Array()
	for i in RIM:
		colors.append(outside)
		indices.append_array([0, i + 1, (i + 1) % RIM + 1])
	RenderingServer.canvas_item_add_triangle_array(_brush.get_canvas_item(), indices, points, colors)


func _band(inner: PackedVector2Array, outer: PackedVector2Array, a: Color, b: Color) -> void:
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for i in RIM * 2:
		colors.append(a if i < RIM else b)
	for i in RIM:
		var j := (i + 1) % RIM
		indices.append_array([i, RIM + i, RIM + j, i, RIM + j, j])
	RenderingServer.canvas_item_add_triangle_array(_brush.get_canvas_item(), indices, inner + outer, colors)

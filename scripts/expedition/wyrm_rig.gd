class_name WyrmRig
extends Node3D
## Ciało Hjaltara (art/models/peaks/hjaltar.glb w członach): łańcuch idący śladem głowy jak wąż. Używają go Hjaltar
## pod lodowcem (GlacierWyrm) i boss (Hjaltar). Wywołujący przesuwa głowę (move_head), rig układa człony za nią.
##   spread: 0 = kolce z błoną złożone wzdłuż ciała, 1 = rozłożone wstęgi (lot),
##   mouth_open: paszcza otwarta (wdech, oddech).

const SEGS := 14
const SEG_L := 2.1
const STEP := 0.3

var size := 1.0
var spread := 0.0
var mouth_open := false
## Ile kołysania w bok dokłada samo ciało (pod lodem i na płycie wije się mimo prostej drogi).
var slither := 0.35

var head: Node3D
var segs: Array[Node3D] = []

var _tail: Node3D
var _mouth: Node3D
var _mouth_open: Node3D
var _fins: Array[Array] = []
var _trail := PackedVector3Array()
var _t := 0.0
var _up := Vector3.UP


func _ready() -> void:
	top_level = true
	var scene := PeaksProps.instance("hjaltar")
	head = Node3D.new()
	head.name = "HeadPivot"
	add_child(head)
	Thawborer._take(scene, "Head", head)
	_mouth = Thawborer._take(scene, "Mouth", head)
	_mouth_open = Thawborer._take(scene, "MouthOpen", head)
	for k in SEGS:
		var pivot := Node3D.new()
		pivot.name = "S%02d" % k
		add_child(pivot)
		Thawborer._take(scene, "Seg%02d" % k, pivot)
		segs.append(pivot)
		var pair := []
		for side: String in ["L", "R"]:
			if scene.find_child("Fin%s%02d" % [side, k], true, false):
				pair.append(Thawborer._take(scene, "Fin%s%02d" % [side, k], pivot))
		_fins.append(pair)
	_tail = Node3D.new()
	_tail.name = "TailPivot"
	add_child(_tail)
	Thawborer._take(scene, "Tail", _tail)
	scene.free()


func body_length() -> float:
	return (SEGS + 1.5) * SEG_L * size


## Ustawia całe ciało prosto za głową (start, przeniesienie).
func reset(at: Vector3, dir: Vector3) -> void:
	_trail.clear()
	var n := int(body_length() / STEP) + 4
	for i in n:
		_trail.append(at - dir.normalized() * STEP * i)
	_place()


## Głowa w nowym miejscu: ślad co STEP metrów, człony idą po nim.
func move_head(to: Vector3, delta: float) -> void:
	_t += delta
	if _trail.is_empty():
		reset(to, Vector3.FORWARD)
		return
	var last := _trail[0]
	var d := to - last
	while d.length() >= STEP:
		last += d.normalized() * STEP
		_trail.insert(0, last)
		d = to - last
	var keep := int(body_length() / STEP) + 4
	if _trail.size() > keep:
		_trail.resize(keep)
	_place(to)


## Wszystkie człony prosto wg krzywej (faza lotu, zawis): `at(k)` dla drogi k metrów za głową.
func follow(curve: Callable, delta: float) -> void:
	_t += delta
	var n := int(body_length() / STEP) + 4
	_trail.resize(n)
	for i in n:
		_trail[i] = curve.call(i * STEP)
	_place(_trail[0])


func at(distance: float) -> Vector3:
	var f := distance / STEP
	var i := clampi(int(f), 0, _trail.size() - 2)
	return _trail[i].lerp(_trail[i + 1], clampf(f - i, 0.0, 1.0))


func forward() -> Vector3:
	return (at(0.0) - at(1.5 * size)).normalized()


func _wave(distance: float, side: Vector3) -> Vector3:
	var k := smoothstep(0.5, 6.0, distance / size)
	return side * sin(distance / size * 0.55 - _t * 2.6) * slither * size * k


func _place(tip := Vector3.INF) -> void:
	var hp := tip if tip != Vector3.INF else _trail[0]
	_put(head, hp, _dir(0.0))
	_mouth.visible = not mouth_open
	_mouth_open.visible = mouth_open
	for k in SEGS:
		var d := (k + 0.75) * SEG_L * size
		var f := _dir(d)
		var side := f.cross(Vector3.UP).normalized()
		_put(segs[k], at(d) + _wave(d, side), f)
		_fold(k)
	var dt := (SEGS + 0.6) * SEG_L * size
	var ft := _dir(dt)
	_put(_tail, at(dt) + _wave(dt, ft.cross(Vector3.UP).normalized()), ft)


func _dir(d: float) -> Vector3:
	var v := at(maxf(0.0, d - 0.9 * size)) - at(d + 0.9 * size)
	return v.normalized() if v.length_squared() > 0.0001 else Vector3.BACK


func _put(node: Node3D, p: Vector3, f: Vector3) -> void:
	var up := Vector3.UP if absf(f.y) < 0.92 else (node.global_basis.y.normalized() if node.is_inside_tree() else Vector3.RIGHT)
	var x := up.cross(f).normalized()
	if x.length_squared() < 0.5:
		x = Vector3.RIGHT
	node.global_transform = Transform3D(Basis(x, f.cross(x), f).orthonormalized().scaled_local(Vector3.ONE * size), p)


## Kolce z błoną: złożone do tyłu albo rozłożone i falujące jak wstęgi.
func _fold(k: int) -> void:
	for j in _fins[k].size():
		var fin := _fins[k][j] as Node3D
		var sd := 1.0 if j == 0 else -1.0
		var back := lerpf(1.12, 0.1 + 0.12 * sin(_t * 2.0 - k * 0.6), spread)
		var lift := lerpf(0.28, 0.25 + 0.4 * sin(_t * 2.4 - k * 0.7), spread)
		fin.basis = Basis(Vector3.BACK, lift * sd) * Basis(Vector3.UP, back * sd)
		fin.scale = Vector3.ONE * lerpf(0.5, 1.0, spread)


## Świecący rdzeń w boku członu najbliżej punktu trafienia: odległość od najbliższego rdzenia (słaby punkt).
func core_distance(p: Vector3) -> float:
	var best := INF
	for s in segs:
		for sd: float in [-1.0, 1.0]:
			best = minf(best, p.distance_to(s.global_transform * Vector3(1.75 * sd, 0.1, 0)))
	return best


## Oczy na końcach sierpa.
func eye_distance(p: Vector3) -> float:
	var best := INF
	for sd: float in [-1.0, 1.0]:
		for u: float in [1.7, 2.6, 3.3]:
			best = minf(best, p.distance_to(head.global_transform * Vector3(u * sd, 0.45, 1.6 - 0.12 * u * u)))
	return best


func mouth_point() -> Vector3:
	return head.global_transform * Vector3(0, -0.55, 1.9)

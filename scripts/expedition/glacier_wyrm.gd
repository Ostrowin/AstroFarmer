class_name GlacierWyrm
extends Node3D
## Hjaltar pod lodowcem (etap 3 Mroźnych Szczytów): przez całą wyprawę przemieszcza się w lodzie. Co kilkadziesiąt sekund
## przepływa pod oknem czystego lodu (widać ciało i świecące rdzenie) albo przechodzi przez tunel: 4 s zapowiedzi
## (tunel drży, sypie się szron, z głębi zbliża się błękitny blask), potem przejście. Kto stoi na drodze, dostaje
## 30 obrażeń i leci w stronę ruchu; we wnęce jest bezpieczny. Nie da się go tu zranić i nie prowadzi do areny.

signal cued(tunnel: int)

const SCALE := 0.62
const SPEED := 15.0
const WINDOW_SPEED := 6.0
const CUE := 4.0
const DAMAGE := 30.0
const GAP := Vector2(28.0, 48.0)
## Co najmniej tyle sekund między przejściami przez tunel, w którym jest gracz.
const TUNNEL_GAP := 55.0

var ice: GlacierIce
var tunnels: Array[IceTunnel] = []
var player: Player
var enabled := true
## Przejście w toku: numer tunelu (-1 = okno albo nic) i czas do wejścia głowy.
var tunnel := -1
var cue := 0.0
var active := false
var passes := 0

var _rig: WyrmRig
var _path := PackedVector3Array()
var _lens := PackedFloat32Array()
var _s := 0.0
var _speed := SPEED
var _left := 20.0
var _since_tunnel := 30.0
var _hit := false
var _light: OmniLight3D
var _frost := 0.0


func _ready() -> void:
	_rig = WyrmRig.new()
	_rig.name = "Rig"
	_rig.size = SCALE
	_rig.slither = 0.5
	add_child(_rig)
	_light = OmniLight3D.new()
	_light.light_color = Color(0.35, 0.8, 1.0)
	_light.light_energy = 7.0
	_light.omni_range = 15.0
	_light.top_level = true
	add_child(_light)
	_stop()


func _stop() -> void:
	active = false
	tunnel = -1
	_rig.visible = false
	_light.visible = false
	_left = randf_range(GAP.x, GAP.y)


func _process(delta: float) -> void:
	if ice == null or player == null:
		return
	_since_tunnel += delta
	if not active:
		if not enabled:
			return
		_left -= delta
		if _left <= 0.0:
			_choose()
		return
	_s += _speed * delta
	var p := _point(_s)
	_rig.move_head(p, delta)
	_light.global_position = p + _rig.forward() * 1.5
	if tunnel >= 0:
		_update_pass(delta)
	if _s > _lens[_lens.size() - 1]:
		if tunnel >= 0:
			tunnels[tunnel].tremble(0.0)
		_stop()


func _choose() -> void:
	var at := ice.tunnel_at(player.global_position)
	if not at.is_empty() and _since_tunnel > TUNNEL_GAP and randf() < 0.75:
		pass_tunnel(int(at["k"]))
	elif not ice.windows.is_empty():
		var best := 0
		var pp := Vector2(player.global_position.x, player.global_position.z)
		for k in ice.windows.size():
			if pp.distance_to(ice.windows[k]["c"]) < pp.distance_to(ice.windows[best]["c"]):
				best = k
		pass_window(best)
	else:
		_left = 10.0


## Pod oknem czystego lodu, wzdłuż jego dłuższej osi.
func pass_window(k: int) -> void:
	var w := ice.windows[k]
	var c: Vector2 = w["c"]
	var ax: Vector2 = w["ax"]
	var y := ice._t.mesh_height_at(c.x, c.y) - 3.6
	var d := 1.0 if randf() < 0.5 else -1.0
	_begin([c - ax * 34.0 * d, c - ax * 8.0 * d, c + ax * 8.0 * d, c + ax * 40.0 * d], [y - 5.0, y, y, y - 6.0], WINDOW_SPEED)
	tunnel = -1


func _begin(pts: Array, ys: Array, speed: float) -> void:
	var path := PackedVector3Array()
	for i in pts.size():
		path.append(Vector3((pts[i] as Vector2).x, ys[i], (pts[i] as Vector2).y))
	_start(path, speed)


func _start(path: PackedVector3Array, speed: float) -> void:
	_path = path
	_lens = PackedFloat32Array([0.0])
	for i in range(1, path.size()):
		_lens.append(_lens[i - 1] + path[i].distance_to(path[i - 1]))
	_s = 0.0
	_speed = speed
	active = true
	_hit = false
	_rig.visible = true
	_light.visible = true
	_rig.reset(path[0], path[1] - path[0])


## Przejście przez tunel: z głębi lodu przez otwór w dół do portalu, przed portalem nurkuje.
func pass_tunnel(k: int) -> void:
	var tn := ice.tunnels[k]
	var path := PackedVector3Array()
	var d := tn.dir(0)
	var lead := SPEED * CUE
	var start := tn.point(0.0) + Vector3(0, 2.0, 0)
	path.append(start - Vector3(d.x, 0.12, d.y) * lead)
	var last := tn.portal - 5
	for i in range(0, last, 2):
		path.append(tn.point(i) + Vector3(0, 2.0, 0))
	var e := tn.dir(last)
	var tip := path[path.size() - 1]
	path.append(tip + Vector3(e.x * 5.0, -4.0, e.y * 5.0))
	path.append(tip + Vector3(e.x * 12.0, -14.0, e.y * 12.0))
	path.append(tip + Vector3(e.x * 16.0, -36.0, e.y * 16.0))
	_start(path, SPEED)
	tunnel = k
	cue = CUE
	passes += 1
	_since_tunnel = 0.0
	cued.emit(k)


func _point(s: float) -> Vector3:
	var i := 0
	while i < _lens.size() - 2 and _lens[i + 1] < s:
		i += 1
	return _path[i].lerp(_path[i + 1], clampf((s - _lens[i]) / maxf(_lens[i + 1] - _lens[i], 0.001), 0.0, 1.0))


func _update_pass(delta: float) -> void:
	cue -= delta
	var tn := ice.tunnels[tunnel]
	tunnels[tunnel].tremble(clampf(1.0 - cue / CUE, 0.0, 1.0))
	_frost -= delta
	var at := ice.tunnel_at(player.global_position)
	var inside := not at.is_empty() and int(at["k"]) == tunnel
	if _frost <= 0.0 and inside:
		_frost = 0.25
		var f := clampf(float(at["f"]) + randf_range(-4.0, 4.0), 0.0, tn.portal)
		Effects.burst(get_parent(), tn.point(f) + Vector3(randf_range(-2, 2), 4.2, randf_range(-2, 2)), Color(0.92, 0.96, 1.0), 6)
	if cue > 0.0 or _hit or not inside:
		return
	# Głowa w tunelu: indeks osi = droga od otworu.
	var head_f := _s - _lens[1]
	var f := float(at["f"])
	if f < head_f + 2.5 and f > head_f - _rig.body_length():
		if ice.in_niche(player.global_position):
			GameState.learn(&"hjaltar", "niche")
			return
		_hit = true
		var d := tn.dir(clampi(int(f), 0, tn.pts.size() - 1))
		player.take_enemy_damage(DAMAGE, Vector3.INF)
		player.push(Vector3(d.x, 0, d.y) * 13.0)
		GameState.learn(&"hjaltar", "tunnel")


## Czy gracz widzi go teraz przez okno (fakt w bazie danych).
func seen_through_window(p: Vector3) -> bool:
	if not active or tunnel >= 0:
		return false
	for w in ice.windows:
		var c: Vector2 = w["c"]
		if Vector2(p.x, p.z).distance_to(c) < 16.0 and Vector2(_rig.at(0.0).x, _rig.at(0.0).z).distance_to(c) < 12.0:
			return true
	return false

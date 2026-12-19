class_name AvalancheMatron
extends ForestCreature
## Avalanche Matron (boss etapu 2 Mroźnych Szczytów, lodowa hala, docs/Mrozne_Szczyty_etap2.md): niski, szeroki
## sześcionóg (ok. 8 m) z wielką kostną tarczą-pługiem na głowie, czapą ubitego śniegu z głazami w koszu z wici na
## grzbiecie i worem-miechem pod szczęką. Życie 1100. Gniazda oczu u dołu tarczy cały czas obrywają ×2.
##   1. Głazy z grzbietu: wić wyrywa głaz albo bryłę lodu i rzuca łukiem (cień rośnie, 1,2 s lotu): głaz 20 i trzy
##      toczące się bryły, lód 12 w kręgu. Strzał w głaz uniesiony w wici strąca go jej na grzbiet: 60 i 2 s ogłuszenia.
##      Gdy gracz podejdzie: szarża z wałem śniegu (25).
##   2. (poniżej 65%) Ryk: 2,5 s nadyma miech (słaby punkt ×2,5; 100 obrażeń w miech przerywa ryk i ogłusza na 3 s),
##      potem ryczy, a 3 s później przez wylot wpada lawina (IceHall.wave_from_mouth).
##   3. (poniżej 30%) Szał z młodymi: wychodzą 3-4 młode, co ok. 6 s tupnięcie strąca sople ze sklepienia.

signal defeated
signal roared
signal pups_requested(count: int)
signal phase_changed(phase: int)

enum State { SLEEP, STALK, LIFT, CHARGE_WIND, CHARGE, BELLOWS, ROAR, STOMP, STUN }

const MODEL := "avalanche_matron"
const HEALTH := 1100.0
const PHASE2 := 0.65
const PHASE3 := 0.3
const WALK := 1.8
const TURN := 1.3
const KEEP := 14.0
const CHARGE_RANGE := 9.0
const CHARGE_WIND := 0.8
const CHARGE_SPEED := 14.0
const CHARGE_TIME := 1.2
const CHARGE_DAMAGE := 25.0
const LIFT_TIME := 1.2
const FLIGHT := 1.2
const BOULDER_DAMAGE := 20.0
const BOULDER_RADIUS := 2.2
const CHUNK_DAMAGE := 6.0
const ICE_DAMAGE := 12.0
const ICE_RADIUS := 3.0
const BOULDER_DROP := 60.0
const EYE_MULT := 2.0
const SAC_MULT := 2.5
const SAC_BREAK := 100.0
const BELLOWS_TIME := 2.5
const ROAR_TIME := 1.2
const WAVE_DELAY := 3.0
const ROAR_GAP := 12.0
const STOMP_GAP := 6.0
const STUN_TIME := 3.0
## Głaz w wici (lokalnie w węźle Throw) i oczy (lokalnie w głowie).
const BOULDER_LOCAL := Vector3(0.0, 4.25, 1.75)
const EYES_LOCAL := Vector3(0.0, 0.4, 1.0)
const EYES_RADIUS := 1.3

var state := State.SLEEP
var phase := 1
var hall: IceHall
var last_hit_point := Vector3.INF
var sac_damage := 0.0
var roars := 0
var stomps := 0

var _t := 0.0
var _timer := 0.0
var _act := 3.0
var _roar_left := 0.0
var _stomp_left := 0.0
var _wave_in := -1.0
var _charge_dir := Vector3.FORWARD
var _charge_hit := false
var _throw_ice := false
var _body: Node3D
var _head: Node3D
var _sac: Node3D
var _throw: Node3D
var _mantle: Node3D
var _shots: Array[Dictionary] = []


func _ready() -> void:
	max_health = HEALTH
	super._ready()
	collision_mask = 0


func scan_id() -> StringName:
	return &"avalanche_matron"


func scan_name() -> String:
	return "Avalanche Matron"


func awake() -> bool:
	return state != State.SLEEP and not dead


func wake() -> void:
	if state == State.SLEEP and not dead:
		state = State.STALK
		_act = 2.5
		Sfx.play(&"roar", global_position)


func _build() -> void:
	var box := BoxShape3D.new()
	box.size = Vector3(4.6, 3.2, 7.6)
	var collision := CollisionShape3D.new()
	collision.shape = box
	collision.position = Vector3(0, 2.0, 0.2)
	add_child(collision)
	_model = Node3D.new()
	add_child(_model)
	_body = PeaksProps.instance(MODEL)
	_model.add_child(_body)
	_head = _body.find_child("Head", true, false) as Node3D
	_sac = _body.find_child("Sac", true, false) as Node3D
	_throw = _body.find_child("Throw", true, false) as Node3D
	_mantle = _body.find_child("Mantle", true, false) as Node3D
	if _throw:
		_throw.scale = Vector3.ONE * 0.05
		_throw.visible = false


func _drop_entry() -> Dictionary:
	return {}


func _death_effect() -> void:
	for k in 6:
		Effects.burst(get_parent(), global_position + Vector3(randf_range(-3, 3), 1.0 + k * 0.5, randf_range(-3, 3)),
			Color(0.9, 0.94, 1.0), 26)
	Sfx.play(&"roar", global_position)
	for s in _shots:
		_free_shot(s)
	_shots.clear()
	defeated.emit()


func _die() -> void:
	super._die()


func take_hit(amount: float, from := Vector3.INF) -> bool:
	if dead:
		return false
	if state == State.SLEEP:
		wake()
	var mult := 1.0
	var hit := last_hit_point
	last_hit_point = Vector3.INF
	if hit != Vector3.INF:
		if state == State.LIFT and _throw and hit.distance_to(_throw.global_transform * BOULDER_LOCAL) < 1.4:
			_boulder_drop()
			return dead
		if state == State.BELLOWS and _sac and hit.distance_to(_sac.global_position) < 1.0 * _sac.scale.x:
			mult = SAC_MULT
			sac_damage += amount * mult
			GameState.learn(&"avalanche_matron", "bellows")
			if sac_damage >= SAC_BREAK:
				_interrupt()
		elif _head and hit.distance_to(_head.global_transform * EYES_LOCAL) < EYES_RADIUS:
			mult = EYE_MULT
			GameState.learn(&"avalanche_matron", "eyes")
	return super.take_hit(amount * mult, from)


## Głaz strącony z wici spada jej na grzbiet.
func _boulder_drop() -> void:
	GameState.learn(&"avalanche_matron", "boulder")
	Effects.burst(get_parent(), global_position + Vector3(0, 4.0, 0), Color(0.5, 0.5, 0.55), 30)
	Sfx.play(&"boom", global_position)
	_hide_throw()
	super.take_hit(BOULDER_DROP, global_position)
	if not dead:
		_stun_for(2.0)


func _interrupt() -> void:
	sac_damage = 0.0
	Effects.burst(get_parent(), _sac.global_position, Color(0.5, 1.0, 0.9), 30)
	_stun_for(STUN_TIME)


func _stun_for(seconds: float) -> void:
	state = State.STUN
	_timer = seconds
	_hide_throw()


func _physics_process(delta: float) -> void:
	_t += delta
	_tick_status(delta)
	if dead:
		return
	_update_shots(delta)
	_pose(delta)
	if state == State.SLEEP:
		return
	var player := _player()
	if player == null:
		return
	_update_phase()
	if _wave_in >= 0.0:
		_wave_in -= delta
		if _wave_in < 0.0 and hall:
			hall.wave_from_mouth()
	var to := _flat(player.global_position - global_position)
	var dist := to.length()
	_timer -= delta
	match state:
		State.STALK:
			_face(to, delta, TURN)
			var want := Vector3.ZERO
			if dist > KEEP + 2.0:
				want = to.normalized()
			elif dist < KEEP - 3.0 and dist > CHARGE_RANGE:
				want = -to.normalized() * 0.6
			_walk(want * WALK, delta)
			_act -= delta
			if phase >= 2:
				_roar_left -= delta
			if phase >= 3:
				_stomp_left -= delta
			if phase >= 2 and _roar_left <= 0.0:
				_start_bellows()
			elif phase >= 3 and _stomp_left <= 0.0:
				state = State.STOMP
				_timer = 0.7
			elif _act <= 0.0:
				if dist < CHARGE_RANGE:
					state = State.CHARGE_WIND
					_timer = CHARGE_WIND
					_charge_dir = to.normalized()
				else:
					_start_lift()
		State.LIFT:
			_face(to, delta, TURN)
			var k := clampf(1.0 - _timer / LIFT_TIME, 0.0, 1.0)
			_throw.scale = Vector3.ONE * lerpf(0.05, 1.0, smoothstep(0.0, 0.6, k))
			if _timer <= 0.0:
				_launch(player)
				_hide_throw()
				_rest(randf_range(2.8, 4.0))
		State.CHARGE_WIND:
			_face(_charge_dir, delta, 3.0)
			_model.position = Vector3(sin(_t * 30.0) * 0.05, 0, 0)
			if _timer <= 0.0:
				_model.position = Vector3.ZERO
				state = State.CHARGE
				_timer = CHARGE_TIME
				_charge_hit = false
				_charge_dir = Vector3(sin(rotation.y), 0, cos(rotation.y))
		State.CHARGE:
			_walk(_charge_dir * CHARGE_SPEED, delta)
			if int(_t * 10.0) % 2 == 0:
				Effects.burst(get_parent(), global_position + _charge_dir * 4.0, Color(0.93, 0.96, 1.0), 6)
			var front := global_position + _charge_dir * 3.6
			if not _charge_hit and _flat(player.global_position - front).length() < 3.0:
				_charge_hit = true
				if _hurt(player, CHARGE_DAMAGE):
					player.knockback(global_position, 14.0)
			if _timer <= 0.0 or _blocked(front):
				_rest(randf_range(2.5, 3.5))
		State.BELLOWS:
			_face(to, delta, TURN * 0.5)
			var k := clampf(1.0 - _timer / BELLOWS_TIME, 0.0, 1.0)
			if _sac:
				_sac.scale = Vector3.ONE * lerpf(1.0, 1.8, k)
			if _timer <= 0.0:
				state = State.ROAR
				_timer = ROAR_TIME
				roars += 1
				Sfx.play(&"roar", global_position)
				GameState.learn(&"avalanche_matron", "roar")
				roared.emit()
				_wave_in = WAVE_DELAY
		State.ROAR:
			if _head:
				_head.rotation.x = lerpf(_head.rotation.x, -0.45, clampf(6.0 * delta, 0.0, 1.0))
			if _sac:
				_sac.scale = _sac.scale.lerp(Vector3.ONE, clampf(3.0 * delta, 0.0, 1.0))
			if _timer <= 0.0:
				_rest(2.0)
		State.STOMP:
			var k := clampf(1.0 - _timer / 0.7, 0.0, 1.0)
			_model.rotation.x = -sin(k * PI) * 0.12
			if _timer <= 0.0:
				_model.rotation.x = 0.0
				stomps += 1
				Sfx.play(&"boom", global_position)
				Effects.burst(get_parent(), global_position + Vector3(0, 0.3, 3.0), Color(0.9, 0.94, 1.0), 24)
				if hall:
					hall.drop_icicles(player.global_position, randi_range(3, 5))
				_stomp_left = STOMP_GAP
				_rest(1.2)
		State.STUN:
			_model.position = Vector3(sin(_t * 20.0) * 0.04, 0, 0)
			if _sac:
				_sac.scale = _sac.scale.lerp(Vector3.ONE, clampf(3.0 * delta, 0.0, 1.0))
			if _timer <= 0.0:
				_model.position = Vector3.ZERO
				_rest(1.0)


func _update_phase() -> void:
	var f := health / max_health
	if phase == 1 and f < PHASE2:
		phase = 2
		_roar_left = 0.5
		phase_changed.emit(2)
	if phase == 2 and f < PHASE3:
		phase = 3
		_stomp_left = 2.0
		phase_changed.emit(3)
		pups_requested.emit(randi_range(3, 4))
		GameState.learn(&"avalanche_matron", "pups")


func _rest(seconds: float) -> void:
	state = State.STALK
	_act = seconds
	if _head:
		_head.rotation.x = 0.0


func _start_lift() -> void:
	state = State.LIFT
	_timer = LIFT_TIME
	_throw_ice = randf() < 0.4
	if _throw:
		_throw.visible = true
		_throw.scale = Vector3.ONE * 0.05


func _start_bellows() -> void:
	state = State.BELLOWS
	_timer = BELLOWS_TIME
	sac_damage = 0.0
	_roar_left = ROAR_GAP
	_hide_throw()


func _hide_throw() -> void:
	if _throw:
		_throw.visible = false
		_throw.scale = Vector3.ONE * 0.05


## Rzut łukiem w miejsce gracza: cień rośnie na ziemi, lot 1,2 s.
func _launch(player: Player) -> void:
	var from := _throw.global_transform * BOULDER_LOCAL if _throw else global_position + Vector3(0, 5, 0)
	var target := player.global_position + player.velocity * Vector3(0.4, 0, 0.4)
	target.y = _ground(target.x, target.z)
	var node := PeaksProps.instance("ice_block" if _throw_ice else "boulder")
	node.top_level = true
	get_parent().add_child(node)
	node.global_position = from
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	var r := ICE_RADIUS if _throw_ice else BOULDER_RADIUS
	cyl.top_radius = r
	cyl.bottom_radius = r
	cyl.height = 0.04
	disc.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.08, 0.1, 0.18, 0.5)
	disc.material_override = mat
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(disc)
	disc.global_position = target + Vector3(0, 0.07, 0)
	_shots.append({"node": node, "shadow": disc, "from": from, "to": target, "t": 0.0, "ice": _throw_ice, "chunks": []})


func _update_shots(delta: float) -> void:
	for s: Dictionary in _shots.duplicate():
		s["t"] = float(s["t"]) + delta
		var t: float = s["t"]
		var node := s["node"] as Node3D
		if t <= FLIGHT:
			var k := t / FLIGHT
			node.global_position = (s["from"] as Vector3).lerp(s["to"], k) + Vector3(0, sin(k * PI) * 6.0, 0)
			node.rotation += Vector3(3.0, 2.0, 1.0) * delta
			(s["shadow"] as Node3D).scale = Vector3.ONE * (0.3 + 0.7 * k)
			if t + delta > FLIGHT:
				_impact(s)
			continue
		# Toczące się bryły po uderzeniu głazu.
		for c: Dictionary in s["chunks"]:
			var cn := c["node"] as Node3D
			if not is_instance_valid(cn):
				continue
			var p: Vector3 = cn.global_position + (c["dir"] as Vector3) * 4.5 * delta
			p.y = _ground(p.x, p.z) + 0.35
			cn.global_position = p
			cn.rotation.x += 6.0 * delta
			var player := _player()
			if not c["hit"] and player and player.global_position.distance_to(p) < 1.0:
				c["hit"] = true
				_hurt(player, CHUNK_DAMAGE)
		if t > FLIGHT + 1.3:
			_free_shot(s)
			_shots.erase(s)


func _impact(s: Dictionary) -> void:
	var at: Vector3 = s["to"]
	var ice: bool = s["ice"]
	var player := _player()
	var r := ICE_RADIUS if ice else BOULDER_RADIUS
	if player and player.global_position.distance_to(at) < r + 0.4:
		_hurt(player, ICE_DAMAGE if ice else BOULDER_DAMAGE)
	Effects.burst(get_parent(), at + Vector3(0, 0.4, 0), Color(0.75, 0.9, 1.0) if ice else Color(0.55, 0.55, 0.6), 26)
	Sfx.play(&"snap" if ice else &"boom", at)
	(s["node"] as Node3D).visible = false
	(s["shadow"] as Node3D).visible = false
	if not ice:
		for k in 3:
			var a := randf() * TAU
			var chunk := PeaksProps.instance("boulder")
			chunk.scale = Vector3.ONE * 0.45
			chunk.top_level = true
			get_parent().add_child(chunk)
			chunk.global_position = at + Vector3(0, 0.35, 0)
			(s["chunks"] as Array).append({"node": chunk, "dir": Vector3(cos(a), 0, sin(a)), "hit": false})


func _free_shot(s: Dictionary) -> void:
	for key: String in ["node", "shadow"]:
		var n := s[key] as Node
		if is_instance_valid(n):
			n.queue_free()
	for c: Dictionary in s["chunks"]:
		if is_instance_valid(c["node"]):
			(c["node"] as Node).queue_free()


func _walk(v: Vector3, delta: float) -> void:
	var next := global_position + v * delta
	if hall:
		var off := _flat(next - hall.global_position)
		var lim := hall.radius * 0.72
		if off.length() > lim:
			next = hall.global_position + off.normalized() * lim
	global_position = Vector3(next.x, _ground(next.x, next.z), next.z)


## Szarża zatrzymuje się na filarze.
func _blocked(front: Vector3) -> bool:
	if hall == null:
		return false
	for pl in hall.pillars:
		if Vector2(front.x - pl.x, front.z - pl.z).length() < 2.0:
			Effects.burst(get_parent(), front + Vector3(0, 1.5, 0), Color(0.6, 0.6, 0.65), 20)
			return true
	return false


func _face(dir: Vector3, delta: float, rate: float) -> void:
	if dir.length_squared() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), clampf(rate * delta, 0.0, 1.0))


## Oddech i kołysanie czapy, miech pulsuje, głowa przy ryku w górze.
func _pose(_delta: float) -> void:
	if _mantle:
		_mantle.position.y = sin(_t * 1.1) * 0.05
	if _sac and state != State.BELLOWS and state != State.ROAR and state != State.STUN:
		_sac.scale = Vector3.ONE * (1.0 + sin(_t * 1.6) * 0.04)
	if _body and state == State.STALK:
		_body.position.y = sin(_t * 1.1) * 0.04

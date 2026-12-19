class_name PrismWarden
extends ForestCreature
## Prism Warden (mini-boss Doliny Kryształowych Golemów, etap 2 Szczytów, docs/Mrozne_Szczyty_etap2.md): geoda na czterech
## kryształowych słupach (ok. 4,5 m), z koroną pięciu pryzmatów i szparą-okiem. Życie 420. Budzi się, gdy gracz wejdzie
## w krąg golemów albo strzeli w golema. Kule się od niego odbijają (smuga wraca w gracza z połową obrażeń), chyba że
## dźwięczy: 2,5 s po własnym tupnięciu albo 2 s po strzale w drzewo Songglass w promieniu 8 m (resonate()). Wtedy
## obrywa ×1,5. Ataki: promień z korony (1 s zapowiedzi, omiata arenę nisko: 15, da się przeskoczyć), tupnięcie
## (wyskok i fala w kręgu: 18, przeskoczyć albo dash), salwa odłamków łukiem (8 za każdy, cień zapowiada miejsce).
## Faza 2 (poniżej 50%): trzy promienie, które kruszą drzewa Songglass.

signal defeated
signal woke

enum State { SLEEP, IDLE, BEAM_CHARGE, BEAM, SLAM_JUMP, SLAM, SHARDS }

const MODEL := "prism_warden"
const HEALTH := 420.0
const RING_MULT := 1.5
const REFLECT := 0.5
const SLAM_RING := 2.5
const TREE_RING := 2.0
const BEAM_CHARGE := 1.0
const BEAM_TIME := 2.6
const BEAM_SWEEP := 2.4
const BEAM_RANGE := 24.0
const BEAM_HEIGHT := 0.85
const BEAM_DAMAGE := 15.0
const SLAM_UP := 0.6
const SLAM_WAVE := 0.8
const SLAM_RADIUS := 10.0
const SLAM_DAMAGE := 18.0
const SHARD_DAMAGE := 8.0
const SHARD_RADIUS := 1.4
const SHARD_FLIGHT := 1.1
const WALK := 1.6
const PHASE2 := 0.5

var state := State.SLEEP
var ringing := 0.0
var phase := 1
## Środek kręgu (wraca tu, nie wychodzi z Doliny).
var home := Vector3.ZERO
var home_radius := 13.0
var trees: Array = []

var _t := 0.0
var _timer := 0.0
var _beam_dir := 0.0
var _beam_hit := false
var _slam_hit := false
var _ground_y := 0.0
var _body: Node3D
var _beams: Array[MeshInstance3D] = []
var _rings: Array[MeshInstance3D] = []
var _wave: MeshInstance3D
var _shards: Array[Dictionary] = []
var _beam_mat: StandardMaterial3D


func _ready() -> void:
	max_health = HEALTH
	super._ready()
	collision_mask = 0


func scan_id() -> StringName:
	return &"prism_warden"


func scan_name() -> String:
	return "Prism Warden"


func awake() -> bool:
	return state != State.SLEEP and not dead


func wake() -> void:
	if state == State.SLEEP and not dead:
		state = State.IDLE
		_timer = 1.5
		Sfx.play(&"chime", global_position, 0.05)
		Effects.burst(get_parent(), global_position + Vector3(0, 3.0, 0), Color(1.0, 0.8, 0.6), 30)
		woke.emit()


func _build() -> void:
	var box := BoxShape3D.new()
	box.size = Vector3(3.2, 3.0, 3.2)
	var collision := CollisionShape3D.new()
	collision.shape = box
	collision.position.y = 2.0
	add_child(collision)
	_model = Node3D.new()
	add_child(_model)
	_body = PeaksProps.instance(MODEL)
	_model.add_child(_body)
	_beam_mat = StandardMaterial3D.new()
	_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_mat.albedo_color = Color(1.0, 0.75, 0.85)
	_beam_mat.emission_enabled = true
	_beam_mat.emission = Color(1.0, 0.55, 0.7)
	_beam_mat.emission_energy_multiplier = 3.0
	for k in 3:
		var box_mesh := BoxMesh.new()
		box_mesh.size = Vector3(0.16, 0.16, BEAM_RANGE)
		var beam := MeshInstance3D.new()
		beam.mesh = box_mesh
		beam.material_override = _beam_mat
		beam.top_level = true
		beam.visible = false
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(beam)
		_beams.append(beam)
	var ring_mat := _beam_mat.duplicate() as StandardMaterial3D
	ring_mat.albedo_color = Color(1.0, 0.85, 0.6)
	ring_mat.emission = Color(1.0, 0.75, 0.4)
	for k in 3:
		var torus := TorusMesh.new()
		torus.inner_radius = 1.9 + 0.7 * k
		torus.outer_radius = 1.95 + 0.7 * k
		var ring := MeshInstance3D.new()
		ring.mesh = torus
		ring.material_override = ring_mat
		ring.position.y = 1.2
		ring.visible = false
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
		_rings.append(ring)
	var wave_mesh := TorusMesh.new()
	wave_mesh.inner_radius = 0.92
	wave_mesh.outer_radius = 1.0
	_wave = MeshInstance3D.new()
	_wave.mesh = wave_mesh
	_wave.material_override = ring_mat
	_wave.top_level = true
	_wave.visible = false
	add_child(_wave)


func _drop_entry() -> Dictionary:
	return {}


func _death_effect() -> void:
	for k in 5:
		Effects.burst(get_parent(), global_position + Vector3(randf_range(-1.5, 1.5), 1.0 + k * 0.6, randf_range(-1.5, 1.5)),
			Color(1.0, 0.75, 0.85) if k % 2 else Color(1.0, 0.85, 0.55), 20)
	Sfx.play(&"snap", global_position)
	_set_beams(false)
	defeated.emit()


## Rezonans: dźwięczy przez `seconds` (wrażliwy, widać pierścienie).
func resonate(seconds: float) -> void:
	if dead:
		return
	if state == State.SLEEP:
		wake()
	ringing = maxf(ringing, seconds)
	GameState.learn(&"prism_warden", "ring")


func take_hit(amount: float, from := Vector3.INF) -> bool:
	if dead:
		return false
	if state == State.SLEEP:
		wake()
	if ringing > 0.0:
		return super.take_hit(amount * RING_MULT, from)
	# Kula odbija się od kryształu i wraca w gracza.
	var player := _player()
	if player:
		var crown := global_position + Vector3(0, 2.6, 0)
		Effects.beam(get_parent(), crown, player.global_position + Vector3(0, 1.2, 0), Color(1.0, 0.7, 0.85, 0.9))
		player.take_damage(amount * REFLECT, global_position)
	GameState.learn(&"prism_warden", "reflect")
	_flash_t = 0.08
	return false


func _physics_process(delta: float) -> void:
	_t += delta
	_tick_status(delta)
	if dead:
		return
	ringing = maxf(0.0, ringing - delta)
	_update_rings()
	_update_shards(delta)
	if state == State.SLEEP:
		_body.position.y = sin(_t * 0.5) * 0.02
		return
	var player := _player()
	if player == null:
		return
	if phase == 1 and health / max_health < PHASE2:
		phase = 2
		GameState.learn(&"prism_warden", "split")
	var to := _flat(player.global_position - global_position)
	var dist := to.length()
	_ground_y = _ground(global_position.x, global_position.z)
	_timer -= delta
	match state:
		State.IDLE:
			_face(to, delta, 2.0)
			var step := Vector3.ZERO
			if dist > 12.0:
				step = to.normalized() * WALK * delta
			elif dist < 6.0:
				step = -to.normalized() * WALK * 0.6 * delta
			var next := global_position + step
			if _flat(next - home).length() < home_radius:
				global_position = next
			global_position.y = _ground_y
			_body.position.y = absf(sin(_t * 3.0)) * 0.06 * float(step != Vector3.ZERO)
			if _timer <= 0.0 and not is_stunned():
				_choose(dist)
		State.BEAM_CHARGE:
			_face(to, delta, 3.0)
			_body.position.y = sin(_t * 30.0) * 0.02
			if _timer <= 0.0:
				state = State.BEAM
				_timer = BEAM_TIME
				_beam_dir = atan2(to.x, to.z) - BEAM_SWEEP * 0.5
				_beam_hit = false
				_set_beams(true)
		State.BEAM:
			_beam_dir += BEAM_SWEEP / BEAM_TIME * delta
			_update_beams(player)
			if _timer <= 0.0:
				_set_beams(false)
				_rest(2.0)
		State.SLAM_JUMP:
			var k := 1.0 - _timer / SLAM_UP
			_body.position.y = sin(k * PI) * 1.2
			if _timer <= 0.0:
				_body.position.y = 0.0
				state = State.SLAM
				_timer = SLAM_WAVE
				_slam_hit = false
				_wave.visible = true
				ringing = maxf(ringing, SLAM_RING)
				Sfx.play(&"boom", global_position)
				Effects.burst(get_parent(), global_position + Vector3(0, 0.3, 0), Color(1.0, 0.85, 0.6), 30)
		State.SLAM:
			var r := SLAM_RADIUS * (1.0 - _timer / SLAM_WAVE)
			_wave.global_position = Vector3(global_position.x, _ground_y + 0.3, global_position.z)
			_wave.scale = Vector3(maxf(r, 0.1), 1.0, maxf(r, 0.1))
			if not _slam_hit and absf(dist - r) < 0.9 and player.is_on_floor() and not player.is_dashing():
				_slam_hit = true
				_hurt(player, SLAM_DAMAGE)
			if _timer <= 0.0:
				_wave.visible = false
				_rest(1.2)
		State.SHARDS:
			_face(to, delta, 3.0)
			if _timer <= 0.0:
				_rest(1.6)


func _choose(dist: float) -> void:
	var roll := randf()
	if dist < 7.0:
		if roll < 0.55:
			_start_slam()
		else:
			_start_beam()
	elif roll < 0.5:
		_start_beam()
	elif roll < 0.85:
		_start_shards()
	else:
		_start_slam()


func _rest(seconds: float) -> void:
	state = State.IDLE
	_timer = seconds


func _start_beam() -> void:
	state = State.BEAM_CHARGE
	_timer = BEAM_CHARGE
	Effects.burst(get_parent(), global_position + Vector3(0, 4.0, 0), Color(1.0, 0.75, 0.85), 16)


func _start_slam() -> void:
	state = State.SLAM_JUMP
	_timer = SLAM_UP


## Salwa odłamków łukiem w miejsce gracza (i obok); cień na ziemi zapowiada miejsce trafienia.
func _start_shards() -> void:
	state = State.SHARDS
	_timer = SHARD_FLIGHT + 0.3
	var player := _player()
	var count := 5 if phase == 2 else 3
	for k in count:
		var target := player.global_position + (Vector3(randf_range(-2.5, 2.5), 0, randf_range(-2.5, 2.5)) if k > 0 else Vector3.ZERO)
		target.y = _ground(target.x, target.z)
		var shard := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(0.35, 0.8, 0.35)
		shard.mesh = prism
		shard.material_override = _beam_mat
		shard.top_level = true
		add_child(shard)
		var shadow := _tell(target)
		_shards.append({"node": shard, "shadow": shadow, "from": global_position + Vector3(0, 3.5, 0), "to": target, "t": -0.12 * k})


func _tell(at: Vector3) -> MeshInstance3D:
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = SHARD_RADIUS
	cyl.bottom_radius = SHARD_RADIUS
	cyl.height = 0.04
	disc.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.35, 0.12, 0.25, 0.45)
	disc.material_override = mat
	disc.top_level = true
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(disc)
	disc.global_position = at + Vector3(0, 0.06, 0)
	return disc


func _update_shards(delta: float) -> void:
	for s: Dictionary in _shards.duplicate():
		s["t"] = float(s["t"]) + delta / SHARD_FLIGHT
		var k := clampf(float(s["t"]), 0.0, 1.0)
		var node := s["node"] as MeshInstance3D
		var p := (s["from"] as Vector3).lerp(s["to"], k) + Vector3(0, sin(k * PI) * 5.0, 0)
		node.global_position = p
		(s["shadow"] as MeshInstance3D).scale = Vector3.ONE * (0.4 + 0.6 * k)
		if float(s["t"]) >= 1.0:
			var player := _player()
			if player and player.global_position.distance_to(s["to"]) < SHARD_RADIUS:
				_hurt(player, SHARD_DAMAGE)
			Effects.burst(get_parent(), s["to"], Color(1.0, 0.75, 0.85), 10)
			node.queue_free()
			(s["shadow"] as Node).queue_free()
			_shards.erase(s)


func _set_beams(on: bool) -> void:
	for k in _beams.size():
		_beams[k].visible = on and (k == 0 or phase == 2)


## Promienie nisko nad ziemią (przeskoczyć); w fazie 2 trzy i kruszą drzewa Songglass.
func _update_beams(player: Player) -> void:
	var origin := global_position + Vector3(0, BEAM_HEIGHT, 0)
	var offsets := [0.0, 0.45, -0.45] if phase == 2 else [0.0]
	for k in _beams.size():
		if k >= offsets.size():
			continue
		var a := _beam_dir + float(offsets[k])
		var dir := Vector3(sin(a), 0, cos(a))
		_beams[k].global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), origin + dir * (BEAM_RANGE * 0.5 + 1.5))
		var to := player.global_position - global_position
		var flat := Vector3(to.x, 0, to.z)
		if not _beam_hit and flat.length() < BEAM_RANGE and flat.length() > 0.5:
			var diff := absf(angle_difference(atan2(flat.x, flat.z), a))
			var above := player.global_position.y - _ground(player.global_position.x, player.global_position.z)
			if diff < deg_to_rad(5.0) and above < BEAM_HEIGHT:
				_beam_hit = true
				_hurt(player, BEAM_DAMAGE)
				GameState.learn(&"prism_warden", "beam")
		if phase == 2:
			for tree in trees:
				var t := tree as SongglassTree
				if t == null or t.broken:
					continue
				var tv := _flat(t.global_position - global_position)
				if tv.length() < BEAM_RANGE and absf(angle_difference(atan2(tv.x, tv.z), a)) < deg_to_rad(3.0):
					t.shatter()


func _update_rings() -> void:
	var on := ringing > 0.0
	for k in _rings.size():
		_rings[k].visible = on
		if on:
			var s := 1.0 + 0.12 * sin(_t * 18.0 + k)
			_rings[k].scale = Vector3(s, 1.0, s)


func _face(to: Vector3, delta: float, rate: float) -> void:
	if to.length_squared() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), clampf(rate * delta, 0.0, 1.0))

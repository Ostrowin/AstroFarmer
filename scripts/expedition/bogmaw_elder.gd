class_name BogmawElder
extends ForestCreature
## Bogmaw Elder (boss etapu 1 Bagien Mgieł): żabo-krokodyl ok. 11 m pod błotnym jeziorem areny. Płaski łeb z oczami
## na kopułach (świecą bursztynem), krzywe zęby, mokra skóra w płytach, wodorosty. Życie 650.
## Śpi z oczami nad błotem na środku jeziora; budzi się, gdy gracz wejdzie na arenę (albo trafi go w oko).
##   Faza 1, zasadzki: pływa pod błotem (bąble zdradzają, gdzie jest). Kiedy gracz jest w zasięgu (jezioro i pas brzegu),
##     na powierzchni pod nim rośnie krąg bąbli (1 s), potem wyskok z ugryzieniem (22). Czasem chwyta i ciągnie do jeziora:
##     3 dashe, żeby się wyrwać (inaczej 8/s). Między atakami wynurza same oczy (słaby punkt: ×2 obrażeń).
##     Co trzeci raz ryczy: z łba rozchodzi się fala po całej arenie, trzeba ją przeskoczyć (14).
##   Faza 2 (poniżej 50%), grzęzawisko: tarza się, arena zamienia się w błoto (gracz ×0,5). Wyskakuje dokładnie pod
##     graczem: 1,2 s wcześniej pod stopami wybrzusza się błoto (pierścień z bąblami). Kępy-wysepki są bezpieczne
##     (tam nie wyskoczy), ale toną po 6 s stania. Snapper na błocie łapie go przy wyskoku (ogłuszenie 3 s).
## Nagroda: projekt Rice Paddy (raz) + ryż ×4, Bogmaw Tooth, etap 2 bagna; latarnia ląduje przy arenie.

signal phase_changed(phase: int)
signal defeated
signal grabbed

enum State { DORMANT, LURK, BUBBLES, LEAP, GRAB, EYES, ROAR, QUAKE, BULGE, TRAPPED, DYING }

## Ścieżki modeli zamiast preload: model wczytuje się przy pierwszym stworze, a nie przy kompilacji
## każdego skryptu, który odwołuje się do tej klasy (inaczej łąka wczytywała modele lasu i bagna).
const MODEL := "res://art/models/marsh/bogmaw.glb"
const MAX_HP := 650.0
## Powierzchnia błotnego jeziora (MarshTerrain: MudLake).
const MUD_Y := 0.035
const HIDE_Y := -4.5
## Oczy na kopułach leżą 2,45 m nad początkiem modelu: tak wystają ok. 0,4 m nad błoto.
const EYES_Y := -2.05
const LEAP_PEAK := 1.4
const LURK_SPEED := 7.0
const BUBBLE_TIME := 1.0
const LEAP_TIME := 1.1
const BITE_DAMAGE := 22.0
const BITE_RADIUS := 2.6
const GRAB_DPS := 8.0
const GRAB_DASHES := 3
const GRAB_MAX := 5.0
const EYES_TIME := 2.6
const EYE_BONUS := 2.0
const ROAR_EVERY := 3
const ROAR_WINDUP := 1.0
const ROAR_DAMAGE := 14.0
const ROAR_SPEED := 9.0
const QUAKE_TIME := 2.5
const BULGE_TIME := 1.2
## Ogłuszenie Snapperem: wartość trzyma TrapPlant (wspólna roślina nie odwołuje się do bossa bagna).
const TRAP_STUN := TrapPlant.BOSS_STUN
const ISLANDS := 5
## Jak daleko za brzeg jeziora sięga wyskokiem (faza 1) i strefa grzęzawiska (faza 2).
const REACH := 4.0
const MIRE_MARGIN := 10.0
## Przód modelu: łeb ok. 4,5 m przed początkiem układu, zawias szczęki 2,5 m.
const HEAD_FWD := 4.5
const EYE_LOCAL := [Vector3(0.82, 2.0, 3.0), Vector3(-0.82, 2.0, 3.0)]

var terrain: MarshTerrain
## Szansa, że ugryzienie w fazie 1 kończy się chwytem.
var grab_chance := 0.35
var arena_center := Vector3.ZERO
var arena_radius := 16.0
var state: State = State.DORMANT
var phase := 1
## Faza 2: arena jest grzęzawiskiem (MarshExpedition spowalnia gracza).
var mire := false
var islands: Array[MudIsland] = []
## Liczniki (HUD, testy).
var leaps := 0
var bites := 0
var grabs := 0
var escapes := 0
var eyes_shown := 0
var roars := 0
var roar_hits := 0
var bulges := 0
var trapped := 0

var _t := 0.0
var _timer := 0.0
var _point := Vector3.ZERO
var _from := Vector3.ZERO
var _bit := false
var _cycle := 0
var _dashes := 0
var _was_dashing := false
var _bubble_t := 0.0
var _body: Node3D
var _jaw: Node3D
var _eye_mats: Array[ShaderMaterial] = []
var _body_shape: CollisionShape3D
var _eye_shapes: Array[CollisionShape3D] = []
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _ring_r := -1.0
var _ring_hit := false
var _ring_center := Vector3.ZERO
var _marker: Node3D
var _marker_mat: StandardMaterial3D
var _bubbles: Array[MeshInstance3D] = []


func _ready() -> void:
	max_health = MAX_HP
	super._ready()
	collision_mask = 0  # pływa i skacze swobodnie
	_expose("eyes")


func scan_id() -> StringName:
	return &"bogmaw_elder"


func scan_name() -> String:
	return "Bogmaw Elder"


func awake() -> bool:
	return state != State.DORMANT and not dead


func grabbing() -> bool:
	return state == State.GRAB


func _build() -> void:
	_model = Node3D.new()
	add_child(_model)
	_body = (load(MODEL) as PackedScene).instantiate() as Node3D
	_model.add_child(_body)
	MarshProps.apply(_body, "bogmaw")
	_jaw = _body.find_child("Jaw", true, false) as Node3D
	for mi in _body.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(i)
			if src and src.resource_name.begins_with("BogEye"):
				var g := (m.get_surface_override_material(i) as ShaderMaterial).duplicate() as ShaderMaterial
				m.set_surface_override_material(i, g)
				_eye_mats.append(g)
	var capsule := CapsuleShape3D.new()
	capsule.radius = 1.4
	capsule.height = 10.5
	_body_shape = CollisionShape3D.new()
	_body_shape.shape = capsule
	_body_shape.rotation.x = PI * 0.5
	_body_shape.position = Vector3(0, 1.2, 0.4)
	add_child(_body_shape)
	for e: Vector3 in EYE_LOCAL:
		var sphere := SphereShape3D.new()
		sphere.radius = 0.6
		var cs := CollisionShape3D.new()
		cs.shape = sphere
		cs.position = e
		add_child(cs)
		_eye_shapes.append(cs)
	# Fala ryku (pierścień po arenie).
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.9
	torus.outer_radius = 1.0
	torus.rings = 96
	_ring.mesh = torus
	_ring.top_level = true
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.albedo_color = Color(0.55, 0.45, 0.25, 0.8)
	_ring.material_override = _ring_mat
	_ring.visible = false
	add_child(_ring)
	# Zapowiedź ataku: krąg bąbli (faza 1) albo wybrzuszone błoto (faza 2).
	_marker = Node3D.new()
	_marker.top_level = true
	_marker.visible = false
	add_child(_marker)
	var mound := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.2
	disc.bottom_radius = 2.0
	disc.height = 0.5
	disc.radial_segments = 24
	mound.mesh = disc
	_marker_mat = StandardMaterial3D.new()
	_marker_mat.albedo_color = Color(0.1, 0.08, 0.045)
	_marker_mat.roughness = 0.15
	_marker_mat.metallic_specular = 0.8
	mound.material_override = _marker_mat
	mound.name = "Mound"
	_marker.add_child(mound)
	var bubble_mat := StandardMaterial3D.new()
	bubble_mat.albedo_color = Color(0.2, 0.18, 0.1)
	bubble_mat.roughness = 0.05
	bubble_mat.metallic_specular = 1.0
	bubble_mat.rim_enabled = true
	bubble_mat.rim = 0.8
	for i in 14:
		var b := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.16
		s.height = 0.24
		s.radial_segments = 10
		s.rings = 5
		b.mesh = s
		b.material_override = bubble_mat
		_marker.add_child(b)
		_bubbles.append(b)


## Które bryły kolizji są wystawione na strzał: "none" (pod błotem), "eyes" (tylko oczy), "all".
func _expose(what: String) -> void:
	_body_shape.disabled = what != "all"
	for cs in _eye_shapes:
		cs.disabled = what == "none"
	collision_layer = 0 if what == "none" else 4


# Boss: Snapper łapie go tylko przy wyskoku (sprawdza to sam wyskok), Boomshroom ogłusza krócej.
func trap(_seconds := 4.0) -> bool:
	return false


func stun(seconds := 3.0) -> void:
	if dead:
		return
	super.stun(seconds * 0.5)


func take_hit(amount: float, from := Vector3.INF) -> bool:
	if dead or state == State.DYING:
		return false
	if state == State.DORMANT:
		wake()
	# Same oczy nad błotem = słaby punkt.
	if state == State.EYES or state == State.DORMANT:
		amount *= EYE_BONUS
		GameState.learn(&"bogmaw_elder", "eyes")
	var killed_now := super.take_hit(amount, from)
	if not dead and phase == 1 and health <= max_health * 0.5:
		_enter_phase_2()
	return killed_now


func wake() -> void:
	if state != State.DORMANT:
		return
	state = State.LURK
	_timer = 1.2
	Sfx.play(&"roar", global_position)
	Effects.burst(get_parent(), Vector3(global_position.x, MUD_Y + 0.3, global_position.z), Color(0.2, 0.16, 0.08), 30)


func _enter_phase_2() -> void:
	phase = 2
	_release_grab(false)
	_hide_marker()
	state = State.QUAKE
	_timer = QUAKE_TIME
	mire = true
	phase_changed.emit(2)
	Sfx.play(&"roar", global_position)
	_spawn_islands()


func _physics_process(delta: float) -> void:
	_t += delta
	_tick_status(delta)
	_update_ring(delta)
	if dead:
		return
	var player := _player()
	var glow := 1.0
	if is_stunned() and state in [State.EYES, State.ROAR, State.TRAPPED]:
		_animate(delta, 0.0, 0.4)
		return
	match state:
		State.DORMANT:
			global_position = arena_center + Vector3(0, EYES_Y - 0.1 + sin(_t * 0.8) * 0.06, 0)
			_expose("eyes")
			if player and _flat(player.global_position - arena_center).length() < arena_radius + 8.0:
				wake()
		State.LURK:
			_lurk(player, delta)
		State.BUBBLES:
			_timer -= delta
			_place_marker(_point, false, 1.0 - _timer / BUBBLE_TIME)
			if _timer <= 0.0:
				_begin_leap()
		State.BULGE:
			_timer -= delta
			_place_marker(_point, true, 1.0 - _timer / BULGE_TIME)
			if _timer <= 0.0:
				_begin_leap()
		State.LEAP:
			_leap(player, delta)
		State.GRAB:
			_grab(player, delta)
		State.EYES:
			_timer -= delta
			global_position.y = EYES_Y + sin(_t * 1.6) * 0.07
			_face(_flat(player.global_position - global_position) if player else Vector3.ZERO, delta, 1.5)
			glow = 1.6
			if _timer <= 0.0:
				_dive()
		State.ROAR:
			_timer -= delta
			_face(_flat(player.global_position - global_position) if player else Vector3.ZERO, delta, 3.0)
			global_position.y = lerpf(global_position.y, -1.1, minf(delta * 4.0, 1.0))
			glow = lerpf(1.5, 5.0, 1.0 - _timer / ROAR_WINDUP)
			_open_jaw(0.15 + 0.6 * (1.0 - _timer / ROAR_WINDUP))
			if _timer <= 0.0:
				_roar()
		State.QUAKE:
			_timer -= delta
			global_position.y = lerpf(global_position.y, -1.4, minf(delta * 2.0, 1.0))
			_model.rotation.z = sin(_t * 6.0) * 0.5
			_open_jaw(0.4 + 0.3 * sin(_t * 9.0))
			if fmod(_t, 0.4) < delta:
				Effects.burst(get_parent(), Vector3(global_position.x, MUD_Y + 0.5, global_position.z) + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4)), Color(0.18, 0.14, 0.08), 26)
			if _timer <= 0.0:
				_model.rotation.z = 0.0
				_dive()
		State.TRAPPED:
			_timer -= delta
			global_position.y = lerpf(global_position.y, MUD_Y - 0.6, minf(delta * 6.0, 1.0))
			_model.rotation.z = sin(_t * 18.0) * 0.06
			_open_jaw(0.1)
			glow = 0.4
			if _timer <= 0.0:
				_model.rotation.z = 0.0
				_dive()
		State.DYING:
			pass
	_animate(delta, glow, 0.0)


# --- Pod błotem ---------------------------------------------------------------

## Płynie pod błotem w stronę gracza; bąble na powierzchni zdradzają, gdzie jest.
func _lurk(player: Player, delta: float) -> void:
	_expose("none")
	_timer -= delta
	var target := arena_center
	if player:
		target = _clamp_lake(player.global_position, 3.0)
	var to := _flat(target - global_position)
	if to.length() > 0.3:
		global_position += to.normalized() * minf(LURK_SPEED * delta, to.length())
		_face(to, delta, 3.0)
	global_position.y = HIDE_Y
	_bubble_t -= delta
	if _bubble_t <= 0.0:
		_bubble_t = 0.35
		Effects.burst(get_parent(), Vector3(global_position.x, MUD_Y + 0.05, global_position.z), Color(0.25, 0.22, 0.12), 4)
	if _timer > 0.0 or player == null:
		return
	if phase == 1:
		if _in_reach(player.global_position):
			_point = _surface(player.global_position)
			state = State.BUBBLES
			_timer = BUBBLE_TIME
		else:
			_after_attack()
	else:
		var island := _island_under(player.global_position)
		if _in_mire(player.global_position) and island == null:
			_point = _surface(player.global_position)
			state = State.BULGE
			_timer = BULGE_TIME
			bulges += 1
			Sfx.play(&"boom", _point)
		else:
			_after_attack()


## Wyskok spod błota: łeb nad wyznaczonym punktem, paszcza otwiera się i kłapie w najwyższym punkcie.
func _begin_leap() -> void:
	_hide_marker()
	leaps += 1
	_bit = false
	var dir := _flat(_point - arena_center)
	dir = dir.normalized() if dir.length() > 0.5 else Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	var base := _point - dir * HEAD_FWD
	global_position = Vector3(base.x, HIDE_Y, base.z)
	rotation.y = atan2(dir.x, dir.z)
	_from = global_position
	state = State.LEAP
	_timer = 0.0
	_expose("all")
	Effects.burst(get_parent(), _point + Vector3(0, 0.4, 0), Color(0.16, 0.12, 0.07), 40)
	Sfx.play(&"roar", _point)
	# Snapper na błocie łapie go przy wyskoku.
	for node in get_tree().get_nodes_in_group("trap_plant"):
		var tp := node as TrapPlant
		if tp and tp.armed() and _flat(tp.global_position - _point).length() < BITE_RADIUS:
			tp.snap_boss()
			trapped += 1
			state = State.TRAPPED
			_timer = TRAP_STUN
			global_position = Vector3(base.x, MUD_Y - 0.6, base.z)
			GameState.learn(&"bogmaw_elder", "snapper")
			Sfx.play(&"stun", _point)
			return


func _leap(player: Player, delta: float) -> void:
	_timer += delta
	var k := clampf(_timer / LEAP_TIME, 0.0, 1.0)
	var bottom := MUD_Y - 2.6
	global_position.y = bottom + (LEAP_PEAK - bottom) * sin(PI * k)
	_model.rotation.x = -0.45 * cos(PI * k)
	if k < 0.42:
		_open_jaw(lerpf(0.2, 1.0, k / 0.42))
	else:
		_open_jaw(lerpf(_jaw.rotation.x if _jaw else 0.0, 0.0, minf(delta * 25.0, 1.0)))
		if not _bit:
			_bit = true
			_bite(player)
			if state == State.GRAB:
				return
	if k >= 1.0:
		_model.rotation.x = 0.0
		Effects.burst(get_parent(), _point + Vector3(0, 0.3, 0), Color(0.16, 0.12, 0.07), 30)
		_after_attack()


func _bite(player: Player) -> void:
	Sfx.play(&"bite", _point)
	if player == null or player.health <= 0.0:
		return
	var d := player.global_position - _point
	if Vector2(d.x, d.z).length() > BITE_RADIUS or absf(d.y) > 3.0:
		return
	if not _hurt(player, BITE_DAMAGE):
		return
	bites += 1
	GameState.learn(&"bogmaw_elder", "bite")
	if phase == 1 and randf() < grab_chance:
		begin_grab()


## Chwyt: gracz w paszczy, Bogmaw ciągnie go do środka jeziora. 3 dashe uwalniają.
func begin_grab() -> void:
	state = State.GRAB
	grabs += 1
	_dashes = 0
	_timer = GRAB_MAX
	var player := _player()
	_was_dashing = player.is_dashing() if player else false
	_expose("all")
	GameState.learn(&"bogmaw_elder", "grab")
	grabbed.emit()


## Szarpnięcie (dash) w paszczy: po GRAB_DASHES gracz się wyrywa.
func struggle() -> void:
	if state != State.GRAB:
		return
	_dashes += 1
	Effects.burst(get_parent(), mouth_point(), Color(0.3, 0.24, 0.14), 10)


func _grab(player: Player, delta: float) -> void:
	_timer -= delta
	_model.rotation.x = lerpf(_model.rotation.x, 0.15, minf(delta * 4.0, 1.0))
	global_position.y = lerpf(global_position.y, -0.9, minf(delta * 3.0, 1.0))
	var to := _flat(arena_center - global_position)
	if to.length() > 2.0:
		global_position += to.normalized() * 1.6 * delta
	_open_jaw(0.35)
	if player == null:
		_release_grab(false)
		return
	player.global_position = mouth_point()
	player.velocity = Vector3.ZERO
	player.take_enemy_damage(GRAB_DPS * delta, Vector3.INF, true)
	# Każde naciśnięcie dashu się liczy (bez czekania na odnowienie dashu).
	var dashing := player.is_dashing()
	if Input.is_action_just_pressed("dash") or (dashing and not _was_dashing):
		struggle()
	_was_dashing = dashing
	if _dashes >= GRAB_DASHES:
		escapes += 1
		_release_grab(true)
	elif _timer <= 0.0 or player.health <= 0.0:
		_release_grab(true)


func _release_grab(throw_out: bool) -> void:
	if state != State.GRAB:
		return
	var player := _player()
	if player and throw_out:
		player.global_position = mouth_point() + Vector3(0, 0.6, 0)
		player.knockback(global_position, 10.0)
	_model.rotation.x = 0.0
	_after_attack()


## Punkt w paszczy (w świecie): tu wisi chwycony gracz.
func mouth_point() -> Vector3:
	return global_transform * Vector3(0, 1.0, 5.2)


## Po ataku: zanurzenie i wynurzone oczy (co trzeci raz ryk).
func _after_attack() -> void:
	_cycle += 1
	if _cycle % ROAR_EVERY == 0:
		state = State.ROAR
		_timer = ROAR_WINDUP
		_expose("all")
		return
	_show_eyes()


func _show_eyes() -> void:
	var player := _player()
	var p := arena_center
	if player:
		var a := randf() * TAU
		p = _clamp_lake(player.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(7.0, 10.0), 4.0)
	global_position = Vector3(p.x, EYES_Y, p.z)
	if player:
		rotation.y = atan2(player.global_position.x - p.x, player.global_position.z - p.z)
	state = State.EYES
	_timer = EYES_TIME if phase == 1 else EYES_TIME * 0.7
	eyes_shown += 1
	_expose("eyes")
	_model.rotation = Vector3.ZERO
	_open_jaw(0.0)
	Effects.burst(get_parent(), Vector3(p.x, MUD_Y + 0.2, p.z), Color(0.2, 0.16, 0.08), 12)


func _dive() -> void:
	state = State.LURK
	_timer = randf_range(1.0, 1.8) if phase == 1 else randf_range(0.8, 1.3)
	_expose("none")
	_open_jaw(0.0)
	Effects.burst(get_parent(), Vector3(global_position.x, MUD_Y + 0.2, global_position.z), Color(0.2, 0.16, 0.08), 14)


func _roar() -> void:
	roars += 1
	Sfx.play(&"roar", global_position)
	_ring_center = Vector3(global_position.x, MUD_Y + 0.15, global_position.z) + global_basis.z * HEAD_FWD
	_ring_r = 1.0
	_ring_hit = false
	Effects.burst(get_parent(), _ring_center + Vector3(0, 0.5, 0), Color(0.3, 0.25, 0.15), 30)
	_dive()


func _update_ring(delta: float) -> void:
	if _ring_r < 0.0:
		_ring.visible = false
		return
	_ring_r += ROAR_SPEED * delta
	var reach := arena_radius + MIRE_MARGIN
	_ring.visible = true
	_ring.global_position = _ring_center
	_ring.scale = Vector3(_ring_r, 1.6, _ring_r)
	_ring_mat.albedo_color.a = 0.8 * (1.0 - _ring_r / reach)
	var player := _player()
	if player and not _ring_hit and not phantom:
		var d := _flat(player.global_position - _ring_center).length()
		if absf(d - _ring_r) < 0.9 and player.is_on_floor() and player.global_position.y < MUD_Y + 2.5:
			_ring_hit = true
			roar_hits += 1
			player.take_enemy_damage(ROAR_DAMAGE, _ring_center)
			player.knockback(_ring_center, 6.0)
	if _ring_r >= reach:
		_ring_r = -1.0
		_ring.visible = false


# --- Zapowiedzi i pomocnicze --------------------------------------------------

## Krąg bąbli (faza 1) albo wybrzuszone błoto z bąblami (faza 2) w punkcie ataku.
func _place_marker(at: Vector3, bulge: bool, k: float) -> void:
	_marker.visible = true
	_marker.global_position = at
	var mound := _marker.get_node("Mound") as MeshInstance3D
	mound.visible = bulge
	if bulge:
		mound.scale = Vector3(1.0, lerpf(0.05, 1.0, k), 1.0)
		mound.position.y = -0.25 + 0.25 * k
	for i in _bubbles.size():
		var a := TAU * i / _bubbles.size() + _t * 0.6
		var r := (2.2 if not bulge else 1.6) * (0.85 + 0.15 * sin(_t * 7.0 + i))
		var pop := fposmod(_t * 2.5 + i * 0.37, 1.0)
		_bubbles[i].position = Vector3(cos(a) * r, (0.05 if not bulge else 0.25 * k) + 0.1 * pop, sin(a) * r)
		_bubbles[i].scale = Vector3.ONE * (0.4 + 0.9 * pop) * (0.5 + 0.7 * k)


func _hide_marker() -> void:
	if _marker:
		_marker.visible = false


func is_marking() -> bool:
	return _marker != null and _marker.visible


func marker_point() -> Vector3:
	return _point


## Wysokość powierzchni w punkcie: błoto jeziora albo brzeg.
func _surface(p: Vector3) -> Vector3:
	var y := maxf(_ground(p.x, p.z), MUD_Y)
	if terrain and terrain.in_arena(p.x, p.z):
		y = MUD_Y
	return Vector3(p.x, y, p.z)


func _clamp_lake(p: Vector3, margin: float) -> Vector3:
	var off := _flat(p - arena_center)
	var lim := maxf(1.0, arena_radius - margin)
	if off.length() > lim:
		off = off.normalized() * lim
	return arena_center + off


## Faza 1: sięga gracza w jeziorze i na pasie brzegu.
func _in_reach(p: Vector3) -> bool:
	return _flat(p - arena_center).length() < arena_radius + REACH


## Faza 2: grzęzawisko obejmuje jezioro i szeroki brzeg.
func _in_mire(p: Vector3) -> bool:
	return _flat(p - arena_center).length() < arena_radius + MIRE_MARGIN


## Czy gracz (punkt) jest w grzęzawisku i nie stoi na kępie: MarshExpedition spowalnia go wtedy do ×0,5.
func mires(p: Vector3) -> bool:
	return mire and not dead and _in_mire(p) and _island_under(p) == null


func _island_under(p: Vector3) -> MudIsland:
	for isl in islands:
		if is_instance_valid(isl) and isl.supports(p):
			return isl
	return null


## Kępy-wysepki w grzęzawisku (faza 2): bezpieczne, ale toną po 6 s stania.
func _spawn_islands() -> void:
	var parent := get_parent()
	if parent == null:
		return
	for i in ISLANDS:
		var isl := MudIsland.new()
		isl.boss = self
		parent.add_child(isl)
		isl.relocate()
		islands.append(isl)


## Losowy punkt grzęzawiska z dala od innych kęp.
func island_spot() -> Vector3:
	for attempt in 30:
		var a := randf() * TAU
		var r := sqrt(randf()) * (arena_radius + MIRE_MARGIN - 3.0)
		var p := arena_center + Vector3(cos(a), 0, sin(a)) * r
		var ok := true
		for isl in islands:
			if is_instance_valid(isl) and isl.visible and _flat(isl.global_position - p).length() < 7.0:
				ok = false
				break
		if ok:
			return _surface(p)
	return _surface(arena_center)


func _open_jaw(amount: float) -> void:
	if _jaw:
		_jaw.rotation.x = amount * 0.85


func _face(dir: Vector3, delta: float, rate: float) -> void:
	if dir.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), minf(delta * rate, 1.0))


func _animate(_delta: float, glow: float, _extra: float) -> void:
	for m in _eye_mats:
		m.set_shader_parameter("strength_in", 3.0 * glow)
		m.set_shader_parameter("strength_out", 3.0 * glow)


func _death_effect() -> void:
	Effects.burst(get_parent(), Vector3(global_position.x, MUD_Y + 0.6, global_position.z), Color(0.18, 0.14, 0.08), 80)
	Sfx.play(&"death", global_position)


## Ginie: wypływa brzuchem do góry i powoli tonie.
func _die() -> void:
	GameState.learn(scan_id(), "kill")
	dead = true
	state = State.DYING
	mire = false
	collision_layer = 0
	_hide_marker()
	_release_grab(false)
	for isl in islands:
		if is_instance_valid(isl):
			isl.sink()
	killed.emit(self)
	_death_effect()
	_drop()
	defeated.emit()
	var tween := create_tween()
	tween.tween_property(self, "global_position:y", MUD_Y - 0.9, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_model, "rotation:z", PI * 0.92, 1.2)
	tween.tween_interval(3.0)
	tween.tween_property(self, "global_position:y", HIDE_Y, 5.0)
	tween.tween_callback(queue_free)


## Nagrody na brzegu najbliżej gracza: projekt Rice Paddy (raz), ryż, Bogmaw Tooth; etap 2 bagna.
func _drop() -> void:
	GameState.add_upgrade(&"marsh_stage2")
	var parent := get_parent()
	if parent == null:
		return
	var player := _player()
	var dir := _flat((player.global_position if player else arena_center + Vector3.FORWARD) - arena_center)
	dir = dir.normalized() if dir.length() > 0.5 else Vector3.FORWARD
	var base := arena_center + dir * (arena_radius + 3.0)
	var entries := [Pickup.entry_for(&"rice", 4), Pickup.entry_for(&"bogmaw_tooth", 1)]
	if not GameState.has_upgrade(&"plan_rice_paddy"):
		entries.append(Pickup.plan_entry(&"plan_rice_paddy", "Rice Paddy"))
	var side := Vector3(-dir.z, 0, dir.x)
	for i in entries.size():
		var p := base + side * (1.6 * (i - (entries.size() - 1) * 0.5))
		var pickup := Pickup.new()
		pickup.setup(entries[i])
		parent.add_child(pickup)
		pickup.global_position = Vector3(p.x, maxf(_ground(p.x, p.z), MUD_Y), p.z)

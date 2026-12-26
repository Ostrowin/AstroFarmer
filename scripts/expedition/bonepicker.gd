class_name Bonepicker
extends ForestCreature
## Bonepicker (mini-boss Kościanego Kurhanu, Bagna Mgieł etap 1): sęp-padlinożerca z łysą różową szyją, białą kryzą
## i postrzępionymi skrzydłami (rozpiętość ok. 8 m). Siedzi w gnieździe z kości na zboczu kurhanu (BoneNest).
## Budzi się, gdy gracz wejdzie na kurhan albo go trafi. Życie 300.
##   Faza 1, nurkowanie: krąży nad graczem. Przed atakiem pod graczem rośnie cień sępa (1,5 s: najpierw idzie za
##     graczem, na ostatnie 0,65 s staje, sęp krzyczy i spada). Trafienie: 12 obrażeń i kradzież 1 przedmiotu z plecaka.
##     Z łupem w szponach (świeci) leci do gniazda; trafiony po drodze upuszcza łup (spada na ziemię).
##     Niedogoniony łup ląduje w gnieździe i wraca po walce.
##   Faza 2 (poniżej 50%), na ziemi: ląduje przy graczu. Z bliska bije skrzydłami (fala, odrzut, 10), z daleka rzuca
##     kośćmi po łuku (14). Kości zatrzymują się na żebrach olbrzyma (osłona) i na ziemi.
## Snapper go nie trzyma, Boomshroom ogłusza na połowę czasu (w powietrzu zawisa, nurkowanie się przerywa).
## Nagroda: nasiona Honeybell ×3, Old Bones ×4, projekt Bone Meal (dopóki gracz go nie zna); gniazdo oddaje łupy.

signal phase_changed(phase: int)
signal stole(entry: Dictionary)
signal dropped_loot(entry: Dictionary)
signal stashed(entry: Dictionary)

enum State { PERCH, TAKEOFF, CIRCLE, MARK, DIVE, CARRY, RETURN, LAND, GROUND, GUST, THROW }

const FLY_MODEL := preload("res://art/models/marsh/bonepicker_fly.glb")
const PERCH_MODEL := preload("res://art/models/marsh/bonepicker_perch.glb")
const MAX_HP := 300.0
## Szpony modelu w locie leżą tyle pod początkiem układu (na ziemi model w locie podnosi się o tyle).
const TALON_DROP := 1.4
const CIRCLE_HEIGHT := 11.0
const CIRCLE_RADIUS := 13.0
const FLY_SPEED := 9.0
const DIVE_EVERY := Vector2(3.5, 6.0)
const MARK_TIME := 1.5
const LOCK_TIME := 0.65
const DIVE_DAMAGE := 12.0
const DIVE_HIT_R := 1.8
const CARRY_SPEED := 7.5
const WALK := 2.4
const GUST_RANGE := 5.0
const GUST_WINDUP := 0.7
const GUST_DAMAGE := 10.0
const GUST_FORCE := 13.0
const THROW_WINDUP := 0.55
const THROW_RANGE := Vector2(6.0, 24.0)
const BONE_DAMAGE := 14.0
## Kurhan: jak daleko poza jego brzeg sęp goni gracza (dalej wraca do gniazda).
const LEASH := 40.0
const SEEDS := 3
const BONES := 4

var terrain: MarshTerrain
var nest: BoneNest
var state: State = State.PERCH
var phase := 1
## Liczniki (HUD, testy).
var dives := 0
var steals := 0
var drops := 0
var stashes := 0
var gusts := 0
var throws := 0
var bones_blocked := 0
var bone_hits := 0

var _t := 0.0
var _timer := 0.0
var _dive_t := 3.0
var _orbit := 0.0
var _vel := Vector3.ZERO
var _target := Vector3.ZERO
var _dive_from := Vector3.ZERO
var _carry: Dictionary = {}
var _land_at := Vector3.ZERO
var _gust_cd := 1.0
var _throw_cd := 1.5
var _grounded := false
var _fly: Node3D
var _perch_model: Node3D
var _wing_l: Node3D
var _wing_r: Node3D
var _grip: Node3D
var _orb: MeshInstance3D
var _shadow: MeshInstance3D
var _shadow_mat: StandardMaterial3D
var _shadow_look: ShaderMaterial  # nowy wygląd: nocą świeci obrys cienia
var _shadow_yaw := 0.0
var _gust_ring: MeshInstance3D
var _gust_mat: StandardMaterial3D
var _gust_r := -1.0
var _fly_shape: CollisionShape3D
var _ground_shape: CollisionShape3D


func _ready() -> void:
	max_health = MAX_HP
	super._ready()
	floor_snap_length = 0.8
	_set_grounded(true)
	_orbit = randf() * TAU


func scan_id() -> StringName:
	return &"bonepicker"


func scan_name() -> String:
	return "Bonepicker"


func awake() -> bool:
	return state != State.PERCH and not dead


func carrying() -> bool:
	return not _carry.is_empty()


func shadow_visible() -> bool:
	return _shadow != null and _shadow.visible


func _build() -> void:
	_model = Node3D.new()
	add_child(_model)
	_fly = FLY_MODEL.instantiate() as Node3D
	_model.add_child(_fly)
	MarshProps.apply(_fly, "bonepicker")
	_wing_l = _fly.find_child("WingL", true, false) as Node3D
	_wing_r = _fly.find_child("WingR", true, false) as Node3D
	_grip = _fly.find_child("Grip", true, false) as Node3D
	if _grip == null:
		_grip = Node3D.new()
		_fly.add_child(_grip)
		_grip.position = Vector3(0, -TALON_DROP, 0.6)
	_perch_model = PERCH_MODEL.instantiate() as Node3D
	_model.add_child(_perch_model)
	MarshProps.apply(_perch_model, "bonepicker")
	# Skradziony przedmiot w szponach: świecąca kula (jak w gnieździe).
	_orb = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.2
	sphere.height = 0.4
	_orb.mesh = sphere
	_orb.material_override = BoneNest.orb_material()
	_orb.visible = false
	_grip.add_child(_orb)
	var light := OmniLight3D.new()
	light.light_color = BoneNest.ORB_COLOR
	light.light_energy = 1.5
	light.omni_range = 4.0
	_orb.add_child(light)
	var fly_sphere := SphereShape3D.new()
	fly_sphere.radius = 1.5
	_fly_shape = CollisionShape3D.new()
	_fly_shape.shape = fly_sphere
	add_child(_fly_shape)
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.8
	capsule.height = 3.0
	_ground_shape = CollisionShape3D.new()
	_ground_shape.shape = capsule
	_ground_shape.position.y = 1.5
	add_child(_ground_shape)
	_build_shadow()
	_gust_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.0
	torus.rings = 48
	_gust_ring.mesh = torus
	_gust_ring.top_level = true
	_gust_mat = StandardMaterial3D.new()
	_gust_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_gust_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_gust_mat.albedo_color = Color(0.85, 0.8, 0.7, 0.6)
	_gust_ring.material_override = _gust_mat
	_gust_ring.visible = false
	add_child(_gust_ring)


## Cień nurkującego sępa: sylwetka (ciało i skrzydła) na siatce dopasowanej do tego, co jest pod spodem (stok, korzeń,
## woda, gniazdo). Nieoświetlona czerń: decal ginie w mgle bagna (rozjaśnia ją światło otoczenia), siatka nie.
func _build_shadow() -> void:
	_shadow = MeshInstance3D.new()
	_shadow.top_level = true
	_shadow.mesh = ImmediateMesh.new()
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow_mat = StandardMaterial3D.new()
	_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shadow_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_shadow_mat.albedo_texture = silhouette_texture()
	_shadow_mat.albedo_color = Color(0.03, 0.02, 0.03, 0.0)
	_shadow_mat.render_priority = 1
	_shadow.material_override = _shadow_mat
	if LandLook.wants_new(&"marsh"):
		_shadow_look = ShaderMaterial.new()
		_shadow_look.shader = preload("res://art/materials/dive_shadow_look.gdshader")
		_shadow_look.set_shader_parameter("silhouette", feather_silhouette())
		_shadow_look.render_priority = 1
		_shadow.material_override = _shadow_look
	_shadow.set_meta("no_outline", true)
	_shadow.visible = false
	add_child(_shadow)


## Sylwetka sępa z rozpostartymi skrzydłami (miękkie brzegi), przód w stronę -V.
static func silhouette_texture() -> ImageTexture:
	var n := 256
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for py in n:
		for px in n:
			var u := (px + 0.5) / n * 2.0 - 1.0
			var v := (py + 0.5) / n * 2.0 - 1.0
			var au := absf(u)
			var body := (1.0 - Vector2(u / 0.15, (v - 0.02) / 0.42).length()) / 0.15
			var head := (1.0 - Vector2(u / 0.07, (v + 0.42) / 0.12).length()) / 0.3
			# Szerokie skrzydła: wypukła krawędź natarcia, tył zwęża się ku końcom, na końcach rozdzielone lotki ("palce").
			var front := -0.15 - 0.05 * sin(au * PI)
			var back := 0.27 - 0.14 * pow(au, 1.5) + 0.07 * sin(au * 42.0) * smoothstep(0.6, 0.88, au)
			var wing := minf(minf(v - front, back - v), 0.95 - au) / 0.025
			var tail := (1.0 - Vector2(u / (0.1 + 0.2 * maxf(0.0, v - 0.3)), (v - 0.48) / 0.2).length()) / 0.2
			var a := clampf(maxf(maxf(body, head), maxf(wing, tail)), 0.0, 1.0)
			img.set_pixel(px, py, Color(1.0, 1.0, 1.0, a))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Sylwetka do nowego wyglądu: pękate ciało, zaokrąglone skrzydła i po cztery grube pióra na końcach.
static func feather_silhouette() -> ImageTexture:
	var n := 192
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var parts := []  # [od, do, promień na początku, promień na końcu]
	parts.append([Vector2(0, -0.2), Vector2(0, 0.28), 0.15, 0.1])
	parts.append([Vector2(0, -0.3), Vector2(0.03, -0.5), 0.07, 0.075])
	for k in 3:
		parts.append([Vector2(0, 0.25), Vector2((k - 1) * 0.17, 0.58), 0.06, 0.05])
	for side: float in [1.0, -1.0]:
		parts.append([Vector2(0, -0.08), Vector2(side * 0.36, -0.2), 0.14, 0.16])
		parts.append([Vector2(side * 0.36, -0.2), Vector2(side * 0.6, -0.08), 0.16, 0.12])
		for k in 4:
			var a := lerpf(-0.35, 1.15, k / 3.0)
			var from := Vector2(side * lerpf(0.6, 0.42, k / 3.0), -0.06)
			parts.append([from, from + Vector2(side * cos(a), sin(a)) * lerpf(0.33, 0.27, k / 3.0), 0.075, 0.045])
	for py in n:
		for px in n:
			var p := Vector2((px + 0.5) / n * 2.0 - 1.0, (py + 0.5) / n * 2.0 - 1.0)
			var d := 1.0
			for q: Array in parts:
				var ab: Vector2 = q[1] - q[0]
				var t := clampf((p - (q[0] as Vector2)).dot(ab) / ab.length_squared(), 0.0, 1.0)
				d = minf(d, p.distance_to((q[0] as Vector2) + ab * t) - lerpf(q[2], q[3], t))
			img.set_pixel(px, py, Color(1.0, 1.0, 1.0, clampf(0.5 - d / 0.03, 0.0, 1.0)))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


# Mini-boss: Snapper go nie trzyma, Boomshroom ogłusza na połowę czasu.
func trap(_seconds := 4.0) -> bool:
	return false


func stun(seconds := 3.0) -> void:
	if dead:
		return
	super.stun(seconds * 0.5)
	if state == State.MARK or state == State.DIVE:
		_end_mark()
		state = State.CIRCLE
	elif state == State.GUST or state == State.THROW:
		state = State.GROUND
		_show_ground_pose()


func take_hit(amount: float, from := Vector3.INF) -> bool:
	if dead:
		return false
	if state == State.PERCH:
		wake()
	var killed_now := super.take_hit(amount, from)
	if not dead and phase == 1 and health <= max_health * 0.5:
		_enter_phase_2()
	return killed_now


func _on_hit() -> void:
	# Trafiony z łupem w szponach upuszcza go.
	if carrying():
		_drop_carry()


func wake() -> void:
	if state != State.PERCH or dead:
		return
	state = State.TAKEOFF
	_timer = 1.4
	_set_grounded(false)
	Sfx.play(&"roar", global_position)
	Effects.burst(get_parent(), global_position + Vector3(0, 1.0, 0), Color(0.3, 0.22, 0.16), 24)


func _enter_phase_2() -> void:
	phase = 2
	phase_changed.emit(2)
	_drop_carry()
	_end_mark()
	var player := _player()
	var p := player.global_position if player else global_position
	_land_at = _land_point(p)
	state = State.LAND
	Sfx.play(&"roar", global_position)


func _physics_process(delta: float) -> void:
	_t += delta
	_tick_status(delta)
	_update_gust_ring(delta)
	if dead:
		return
	var player := _player()
	match state:
		State.PERCH:
			_perch_idle(player, delta)
		State.TAKEOFF:
			_timer -= delta
			_fly_toward(_perch_point() + Vector3(0, CIRCLE_HEIGHT, 0), FLY_SPEED, delta, 2.0)
			_wings(sin(_t * 7.0) * 0.6, 0.0)
			if _timer <= 0.0:
				state = State.CIRCLE
				_dive_t = randf_range(1.5, 2.5)
		State.CIRCLE:
			_circle(player, delta)
		State.MARK:
			_mark(player, delta)
		State.DIVE:
			_dive(player, delta)
		State.CARRY:
			_carry_home(delta)
		State.RETURN:
			var seat := _perch_point()
			_fly_toward(seat + Vector3(0, TALON_DROP, 0), FLY_SPEED, delta, 2.0)
			_wings(sin(_t * 5.0) * 0.45, 0.2)
			if global_position.distance_to(seat + Vector3(0, TALON_DROP, 0)) < 0.8:
				state = State.PERCH
				_set_grounded(true)
				global_position = seat
		State.LAND:
			_fly_toward(_land_at + Vector3(0, TALON_DROP, 0), FLY_SPEED * 1.2, delta, 3.0)
			_wings(sin(_t * 8.0) * 0.7, 0.0)
			if global_position.distance_to(_land_at + Vector3(0, TALON_DROP, 0)) < 1.0:
				_set_grounded(true)
				global_position = _land_at + Vector3(0, 0.2, 0)
				state = State.GROUND
				_gust_cd = 1.2
				_throw_cd = 1.0
				Effects.burst(get_parent(), _land_at + Vector3(0, 0.3, 0), Color(0.45, 0.38, 0.25), 30)
		State.GROUND, State.GUST, State.THROW:
			_ground_fight(player, delta)


# --- Faza 1 -----------------------------------------------------------------

func _perch_idle(player: Player, delta: float) -> void:
	_perch_model.rotation.z = sin(_t * 0.7) * 0.03
	if player == null or terrain == null:
		return
	var to := _flat(player.global_position - global_position)
	if to.length() < 45.0:
		rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), minf(delta * 1.5, 1.0))
	if terrain.in_barrow(player.global_position.x, player.global_position.z, -2.0):
		wake()


func _circle(player: Player, delta: float) -> void:
	if player == null:
		return
	if is_stunned():
		_vel = _vel.lerp(Vector3.ZERO, minf(delta * 2.0, 1.0))
		global_position += _vel * delta
		_wings(sin(_t * 3.0) * 0.3, 0.1)
		return
	var c := _hunt_center(player.global_position)
	_orbit += delta * FLY_SPEED / CIRCLE_RADIUS
	var goal := c + Vector3(cos(_orbit), 0, sin(_orbit)) * CIRCLE_RADIUS
	goal.y = _ground(c.x, c.z) + CIRCLE_HEIGHT + sin(_t * 0.7) * 1.0
	_fly_toward(goal, FLY_SPEED * 1.3, delta, 1.6)
	# Sęp szybuje: skrzydła prawie nieruchome, co jakiś czas kilka machnięć.
	var flap := sin(_t * 6.0) * 0.5 if fmod(_t, 6.0) < 1.2 else 0.1 + sin(_t * 1.3) * 0.04
	_wings(flap, 0.0)
	if _far_from_barrow(player.global_position):
		state = State.RETURN
		return
	_dive_t -= delta
	if _dive_t <= 0.0 and _flat(player.global_position - Vector3(terrain.barrow.x, 0, terrain.barrow.y)).length() < terrain.barrow.z + 12.0:
		begin_mark()


## Zapowiedź nurkowania: cień pod graczem zaczyna rosnąć.
func begin_mark() -> void:
	state = State.MARK
	_timer = MARK_TIME
	var player := _player()
	_target = player.global_position if player else global_position
	_shadow.visible = true
	if _shadow_look:  # kolor ostrzeżeń krainy ustawia MarshMood na pałkach przy łęgach
		_shadow_look.set_shader_parameter("accent", MarshProps.material("Cattail", "m_reeds").get_shader_parameter("tip_color"))


func _mark(player: Player, delta: float) -> void:
	_timer -= delta
	if player and _timer > LOCK_TIME:
		_target = player.global_position  # cień idzie za graczem
	var k := 1.0 - _timer / MARK_TIME
	_place_shadow(lerpf(0.35, 1.0, k), lerpf(0.15, 0.9, k))
	# Sęp ustawia się wysoko za celem, skrzydła w górę.
	var away := _flat(global_position - _target)
	away = away.normalized() if away.length() > 0.5 else Vector3.BACK
	_fly_toward(_target + away * 8.0 + Vector3(0, 9.0, 0), FLY_SPEED * 1.8, delta, 3.0)
	_wings(0.45, 0.25)
	if _timer <= LOCK_TIME:
		state = State.DIVE
		_dive_from = global_position
		_timer = LOCK_TIME
		Sfx.play(&"roar", global_position)


func _dive(player: Player, delta: float) -> void:
	_timer -= delta
	var k := clampf(1.0 - _timer / LOCK_TIME, 0.0, 1.0)
	var to := _target + Vector3(0, TALON_DROP * 0.7, 0)
	var prev := global_position
	global_position = _dive_from.lerp(to, k * k)
	_face_dir(global_position - prev, delta, 8.0)
	_fly.rotation.x = lerpf(0.2, 0.9, k)
	_wings(0.35, 1.0)
	_place_shadow(1.0, 0.9)
	if _timer <= 0.0:
		impact()


## Uderzenie nurkującego sępa w cel: obrażenia i kradzież, jeśli gracz nie uciekł z cienia.
func impact() -> bool:
	dives += 1
	_end_mark()
	_fly.rotation.x = 0.0
	Effects.burst(get_parent(), _target + Vector3(0, 0.3, 0), Color(0.42, 0.33, 0.22), 26)
	Sfx.play(&"dash", _target)
	var player := _player()
	var hit := false
	if player and player.health > 0.0:
		var d := player.global_position - _target
		if Vector2(d.x, d.z).length() < DIVE_HIT_R and absf(d.y) < 2.5:
			hit = _hurt(player, DIVE_DAMAGE)
	_vel = Vector3(0, 6.0, 0)
	if hit and _steal():
		state = State.CARRY
	else:
		state = State.CIRCLE
	_dive_t = randf_range(DIVE_EVERY.x, DIVE_EVERY.y)
	return hit


## Kradnie jeden przedmiot z plecaka (losowo). Zwraca true, jeśli było co ukraść.
func _steal() -> bool:
	var run := GameState.run
	if run == null or run.backpack.is_empty():
		return false
	var ids: Array = run.backpack.keys()
	var id: StringName = ids[randi() % ids.size()]
	if not run.remove_item(id, 1):
		return false
	_carry = Pickup.entry_for(id, 1)
	_carry["dropped"] = true  # podniesienie z powrotem nie podnosi Przebudzenia
	steals += 1
	_orb.visible = true
	GameState.learn(&"bonepicker", "steal")
	stole.emit(_carry)
	return true


func _carry_home(delta: float) -> void:
	var seat := _perch_point()
	var goal := seat + Vector3(0, TALON_DROP + 0.4, 0)
	var flat := _flat(goal - global_position).length()
	if flat > 6.0:
		goal.y = maxf(goal.y, _ground(global_position.x, global_position.z) + 6.0)
	_fly_toward(goal, CARRY_SPEED, delta, 2.0)
	_wings(sin(_t * 5.0) * 0.55, 0.0)  # ciężko macha z łupem
	if global_position.distance_to(seat + Vector3(0, TALON_DROP + 0.4, 0)) < 1.2:
		_stash()


func _stash() -> void:
	if carrying():
		var entry := _carry
		_carry = {}
		_orb.visible = false
		stashes += 1
		if nest:
			nest.store(entry)
		stashed.emit(entry)
	state = State.CIRCLE
	_dive_t = randf_range(DIVE_EVERY.x, DIVE_EVERY.y)


## Upuszcza łup: przedmiot spada na ziemię (albo na wodę) pod sępem.
func _drop_carry() -> void:
	if not carrying():
		return
	var entry := _carry
	_carry = {}
	_orb.visible = false
	drops += 1
	var parent := get_parent()
	if parent == null:
		return
	var from := _grip.global_position
	var pickup := Pickup.new()
	pickup.setup(entry)
	parent.add_child(pickup)
	var floor_y := _ground(from.x, from.z)
	from.y = maxf(from.y, floor_y)  # tuż po uderzeniu szpony bywają pod powierzchnią stoku
	pickup.global_position = from
	if from.y > floor_y + 0.05:
		var fall := sqrt(2.0 * (from.y - floor_y) / 9.8)
		pickup.create_tween().tween_property(pickup, "global_position:y", floor_y, fall).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	GameState.learn(&"bonepicker", "drop")
	dropped_loot.emit(entry)


func _end_mark() -> void:
	if _shadow:
		_shadow.visible = false
	if _fly:
		_fly.rotation.x = 0.0


func _place_shadow(size: float, alpha: float) -> void:
	var dir := _flat(_target - global_position)
	if dir.length() > 0.3:
		_shadow_yaw = atan2(-dir.x, -dir.z)
	_shadow_mat.albedo_color.a = alpha
	if _shadow_look:
		_shadow_look.set_shader_parameter("strength", alpha)
	_shadow.global_transform = Transform3D.IDENTITY
	var half := 2.6 * size
	var turn := Basis(Vector3.UP, _shadow_yaw)
	var space := get_world_3d().direct_space_state
	const N := 7
	var pts: Array[Vector3] = []
	for i in N + 1:
		for j in N + 1:
			var p := _target + turn * Vector3((float(i) / N - 0.5) * 2.0 * half, 0, (float(j) / N - 0.5) * 2.0 * half)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, _target.y + 3.0, p.z), Vector3(p.x, _target.y - 8.0, p.z), 1))
			p.y = (hit["position"].y if not hit.is_empty() else _ground(p.x, p.z)) + 0.06
			pts.append(p)
	var im := _shadow.mesh as ImmediateMesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in N:
		for j in N:
			var quad := [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]
			for q: Array in quad:
				im.surface_set_uv(Vector2(float(q[0]) / N, float(q[1]) / N))
				im.surface_add_vertex(pts[int(q[0]) * (N + 1) + int(q[1])])
	im.surface_end()


# --- Faza 2 -----------------------------------------------------------------

func _ground_fight(player: Player, delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	var move := Vector3.ZERO
	if player and not is_stunned():
		var to := _flat(player.global_position - global_position)
		var dist := to.length()
		match state:
			State.GROUND:
				_show_ground_pose()
				_gust_cd -= delta
				_throw_cd -= delta
				if _far_from_barrow(player.global_position):
					var home := _flat(_perch_point() - global_position)
					if home.length() > 1.5:
						move = home.normalized() * WALK
						_face_dir(home, delta, 3.0)
				else:
					_face_dir(to, delta, 4.0)
					if dist > 9.0:
						move = to.normalized() * WALK
					if dist < GUST_RANGE and _gust_cd <= 0.0:
						begin_gust()
					elif dist > THROW_RANGE.x and dist < THROW_RANGE.y and _throw_cd <= 0.0:
						begin_throw()
				_perch_model.position.y = absf(sin(_t * 7.0)) * 0.1 if move.length() > 0.1 else 0.0
			State.GUST:
				_timer -= delta
				_face_dir(to, delta, 4.0)
				var k := 1.0 - _timer / GUST_WINDUP
				_wings(lerpf(0.2, 0.9, k) + sin(_t * 14.0) * 0.1 * k, -0.2)
				if _timer <= 0.0:
					_gust(player)
			State.THROW:
				_timer -= delta
				_face_dir(to, delta, 6.0)
				_perch_model.rotation.x = -0.35 * (1.0 - _timer / THROW_WINDUP)
				if _timer <= 0.0:
					_throw_bone(player)
	velocity.x = move.x
	velocity.z = move.z
	move_and_slide()


## Bicie skrzydłami: sęp podrywa się (model w locie, szpony na ziemi), skrzydła w górę.
func begin_gust() -> void:
	state = State.GUST
	_timer = GUST_WINDUP
	_fly.visible = true
	_perch_model.visible = false
	_fly.position.y = TALON_DROP


func _gust(player: Player) -> void:
	gusts += 1
	_gust_cd = 3.2
	state = State.GROUND
	Sfx.play(&"dash", global_position)
	Effects.burst(get_parent(), global_position + Vector3(0, 0.4, 0), Color(0.55, 0.48, 0.35), 34)
	_gust_r = 0.8
	if player and _flat(player.global_position - global_position).length() < GUST_RANGE + 0.6:
		if _hurt(player, GUST_DAMAGE):
			player.knockback(global_position, GUST_FORCE)
	_show_ground_pose()


func _update_gust_ring(delta: float) -> void:
	if _gust_r < 0.0:
		_gust_ring.visible = false
		return
	_gust_r += 14.0 * delta
	_gust_ring.visible = true
	_gust_ring.global_position = global_position + Vector3(0, 0.4, 0)
	_gust_ring.scale = Vector3(_gust_r, 1.0, _gust_r)
	_gust_mat.albedo_color.a = 0.6 * (1.0 - _gust_r / (GUST_RANGE + 1.0))
	if _gust_r > GUST_RANGE + 1.0:
		_gust_r = -1.0


func begin_throw() -> void:
	state = State.THROW
	_timer = THROW_WINDUP


func _throw_bone(player: Player) -> void:
	throws += 1
	_throw_cd = randf_range(2.2, 3.2)
	state = State.GROUND
	_perch_model.rotation.x = 0.25
	create_tween().tween_property(_perch_model, "rotation:x", 0.0, 0.3)
	if player == null:
		return
	var start := global_position + Vector3(0, 2.7, 0) + global_basis.z * 0.6
	var dist := _flat(player.global_position - global_position).length()
	var flight := clampf(dist / 14.0, 0.7, 1.5)
	var aim := player.global_position + Vector3(0, 0.9, 0) + Vector3(player.velocity.x, 0, player.velocity.z) * flight * 0.5
	var bone := BoneThrow.new()
	bone.damage = BONE_DAMAGE if not phantom else 0.0
	bone.owner_boss = self
	get_parent().add_child(bone)
	bone.launch(start, aim, flight)
	Sfx.play(&"throw", start)


func _show_ground_pose() -> void:
	_fly.visible = false
	_fly.position.y = 0.0
	_perch_model.visible = true


# --- Ruch i wygląd ----------------------------------------------------------

func _set_grounded(on: bool) -> void:
	_grounded = on
	_fly.visible = not on
	_perch_model.visible = on
	_fly.position.y = 0.0
	_fly.rotation = Vector3.ZERO
	_fly_shape.disabled = on
	_ground_shape.disabled = not on
	collision_mask = 1 if on else 0
	velocity = Vector3.ZERO


func _fly_toward(goal: Vector3, speed: float, delta: float, accel: float) -> void:
	var to := goal - global_position
	var want := to.normalized() * minf(speed, to.length() * 2.0) if to.length() > 0.01 else Vector3.ZERO
	var before := _vel
	_vel = _vel.lerp(want, minf(delta * accel, 1.0))
	global_position += _vel * delta
	_face_dir(_vel, delta, 3.0)
	# Przechył w zakręcie.
	var turn := _flat(before).signed_angle_to(_flat(_vel), Vector3.UP) / maxf(delta, 0.001)
	_fly.rotation.z = lerpf(_fly.rotation.z, clampf(-turn * 0.25, -0.6, 0.6), minf(delta * 3.0, 1.0))


func _face_dir(dir: Vector3, delta: float, rate: float) -> void:
	var flat := _flat(dir)
	if flat.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(flat.x, flat.z), minf(delta * rate, 1.0))


## Skrzydła: `lift` = kąt w górę (machanie), `sweep` = złożenie do tyłu (nurkowanie).
func _wings(lift: float, sweep: float) -> void:
	if _wing_l:
		_wing_l.rotation = Vector3(0, sweep, lift)
	if _wing_r:
		_wing_r.rotation = Vector3(0, -sweep, -lift)


## Gdzie krążyć: nad graczem, ale nie dalej niż kawałek za brzegiem kurhanu.
func _hunt_center(p: Vector3) -> Vector3:
	if terrain == null:
		return p
	var c := Vector3(terrain.barrow.x, 0, terrain.barrow.y)
	var off := _flat(p - c)
	var lim := terrain.barrow.z + 8.0
	if off.length() > lim:
		off = off.normalized() * lim
	return c + off


func _far_from_barrow(p: Vector3) -> bool:
	if terrain == null:
		return false
	return _flat(p - Vector3(terrain.barrow.x, 0, terrain.barrow.y)).length() > terrain.barrow.z + LEASH


## Miejsce lądowania w fazie 2: 6 m od gracza w stronę środka kurhanu (na suchym).
func _land_point(p: Vector3) -> Vector3:
	var c := Vector3(terrain.barrow.x, 0, terrain.barrow.y) if terrain else p
	var dir := _flat(c - p)
	dir = dir.normalized() if dir.length() > 0.5 else Vector3.FORWARD
	var at := p + dir * 6.0
	if terrain and terrain.water_depth(at.x, at.z) > 0.0:
		at = c + _flat(p - c).normalized() * 6.0
	at.y = _ground(at.x, at.z)
	return at


func _perch_point() -> Vector3:
	return nest.seat() if nest else global_position


func _death_effect() -> void:
	Effects.burst(get_parent(), global_position + Vector3(0, 1.2, 0), Color(0.25, 0.18, 0.12), 60)
	Effects.burst(get_parent(), global_position + Vector3(0, 1.6, 0), Color(0.9, 0.86, 0.78), 30)
	Sfx.play(&"death", global_position)


## Ginie także w locie: spada na ziemię, potem znika.
func _die() -> void:
	if not phantom:
		GameState.learn(scan_id(), "kill")
	dead = true
	collision_layer = 0
	_end_mark()
	_drop_carry()
	killed.emit(self)
	_death_effect()
	_drop()
	var floor_y := _ground(global_position.x, global_position.z)
	var tween := create_tween()
	if global_position.y > floor_y + 0.3:
		tween.tween_property(self, "global_position:y", floor_y, clampf(sqrt(2.0 * (global_position.y - floor_y) / 9.8), 0.2, 1.6)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(_model, "scale", Vector3(1.2, 0.06, 1.2), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)


## Nagrody pod sępem: nasiona Honeybell, Old Bones i projekt Bone Meal (raz).
func _drop() -> void:
	var parent := get_parent()
	if parent == null or phantom:
		return
	var entries := [Pickup.entry_for(&"seed_honeybell", SEEDS), Pickup.entry_for(&"old_bones", BONES)]
	if not GameState.has_upgrade(&"plan_bone_meal"):
		entries.append(Pickup.plan_entry(&"plan_bone_meal", "Bone Meal"))
	for i in entries.size():
		var a := TAU * i / entries.size()
		var p := global_position + Vector3(cos(a), 0, sin(a)) * 1.6
		p.y = _ground(p.x, p.z)
		var pickup := Pickup.new()
		pickup.setup(entries[i])
		parent.add_child(pickup)
		pickup.global_position = p

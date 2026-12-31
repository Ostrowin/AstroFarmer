class_name Weepstalker
extends Creature
## Weepstalker: wielki drapieżnik łąki. Śpi jako zwykłe drzewo ze wstęgami, wstaje na trzech nogach i bije wstęgami.
## Zachowanie (sen, patrol, polowanie według Danger, ucieczka, pułapki) ma z Creature, tak jak Thornback.
## Tu jest wygląd i ruch: nogi same stawiają kroki, wstęgi biorą zamach, wnętrze odsłania się po przebudzeniu.
## Czuły punkt to niebieska kropla pod brzuchem. Śpiącego zdradza to, że korona oddycha, a kropla lekko świeci.
## Siatki: tools/meadow_models/weepstalker.gd, szkic: art/source/sketches/meadow_big_2_weepstalker_day.jpg.

const PARTS := "res://art/models/creatures/weepstalker.scn"
const COLORS := [["1e2050", "44488c"], ["8c2c58", "f0607a"], ["c4504c", "ff9a6c"], ["0c0a24", "2c2a60"], ["2c3cd8", "5c74ff"]]
const EYES := Color("d8ff4c")
const THIGH := 2.9
const SHIN := 2.7
const ANKLE := 0.55
const WAKE_TIME := 1.3
## Nocna poświata na krawędzi, gdy już stoi: w ciemności widać całe nogi.
const EDGE_AWAKE := 6.0
## Kierunki nóg (radiany, przód to -Z): dwie z przodu, jedna z tyłu.
const LEGS := [-0.95, 0.95, PI]
## Oczy: x, y na bryle, półszerokość, półwysokość, przechył.
const EYE_SPOTS := [[-0.82, 0.3, 0.33, 0.085, -0.42], [-0.3, 0.62, 0.2, 0.055, -0.15], [0.2, 0.22, 0.38, 0.09, 0.2], [0.72, 0.58, 0.24, 0.06, 0.45]]
## Wstęgi do bicia: strona, wielkość, faza. Dwie pierwsze uderzają.
const ARMS := [[1.0, 1.0, 0.0], [-1.0, 0.94, 1.7], [1.0, 0.72, 3.1], [-1.0, 0.68, 4.4]]
const ARM_STEPS := 14
## Zapowiedź ciosu: przez cały zamach bijące wstęgi świecą kolorem oczu, a po ciosie szybko gasną (decyzja autora 2026-12-31).
const TELL := [Color("7fae1c"), EYES]
const TELL_RISE := 0.1
const TELL_FADE := 0.15
## Siła świecenia w dzień i w nocy.
const TELL_DAY := 0.55
const TELL_NIGHT := 0.95

var _skin: ShaderMaterial
var _awake := 0.0       # 0 = drzewo, 1 = stoi na nogach
var _fall := 0.0        # 1 = leży po śmierci
var _speed := 0.0
var _top := 7.0         # wysokość czubka korony
var _crown: Node3D
var _curtain: Node3D
var _core: Node3D       # ciemna bryła z oczami i kroplą
var _drop: Node3D
var _eyes: Array[Node3D] = []
var _legs: Array[Array] = []        # [udo, goleń, stopa]
var _feet: Array[Vector3] = []      # gdzie stoją stopy (świat)
var _from: Array[Vector3] = []
var _step: Array[float] = [1.0, 1.0, 1.0]  # 1 = stopa na ziemi
var _arms: Array[PackedVector3Array] = []
var _arm_mesh := ArrayMesh.new()     # wstęgi, które tylko falują
var _hit_mesh := ArrayMesh.new()     # dwie bijące wstęgi, z własnym materiałem
var _hit_skin: ShaderMaterial
var _tell := 0.0        # 0 = zwykłe wstęgi, 1 = pełna zapowiedź ciosu
var _face := 0.0        # 1 = uniesione wstęgi odwrócone płasko do farmera, żeby było widać całą szerokość
var _strike := Vector3(0, 0.6, -3.5)
var _stuck := 0.0       # jak długo stoi mimo chęci ruchu
var _around := 0.0      # ile jeszcze obchodzi przeszkodę
var _side := 1.0


func _init() -> void:
	walk_speed = 2.2
	run_speed = 5.4
	attack_damage = 20.0
	attack_range = 4.4
	wake_range = 5.0
	max_health = 160.0
	windup_time = 0.8


func _ready() -> void:
	super()
	# Bryła na nogach: podstawa, środek z kroplą i wysokie ciało. Obrót modelu nie zmienia kolizji, więc wszystko jest okrągłe.
	var base := find_children("*", "CollisionShape3D", false, false)[0] as CollisionShape3D
	(base.shape as SphereShape3D).radius = 0.9
	base.position.y = 0.9
	var middle := CapsuleShape3D.new()
	middle.radius = 0.7
	middle.height = 3.4
	_add_shape(middle, 2.3)
	var top := SphereShape3D.new()
	top.radius = 1.4
	_add_shape(top, 4.5)


func _add_shape(shape: Shape3D, height: float) -> void:
	var holder := CollisionShape3D.new()
	holder.shape = shape
	holder.position.y = height
	add_child(holder)


func get_scan_info() -> Dictionary:
	return {"id": &"weepstalker", "name": "Weepstalker"}


## Czuły punkt (docs/Wrogowie_zasady.md): kropla pod brzuchem.
func crit_spot() -> Array:
	return [_drop, Vector3(0, -0.05, 0), 0.4]


## Czy już stoi i może iść.
func is_up() -> bool:
	return _awake >= 1.0


func _alert() -> void:
	super()
	if not is_up():
		_attack_cooldown = maxf(_attack_cooldown, WAKE_TIME)


func _set_state(new_state: State) -> void:
	super(new_state)
	if _model == null:
		return
	_zzz.visible = false  # śpiący ma wyglądać jak drzewo
	var bright: float = {State.DEAD: 0.0, State.SLEEP: 0.0, State.CHASE: 2.2, State.WINDUP: 3.2}.get(new_state, 1.3)
	_eye_material.albedo_color = EYES if bright > 0.0 else Color("0c0a24")
	_eye_material.emission = EYES
	_eye_material.emission_energy_multiplier = bright


func _die() -> void:
	_set_state(State.DEAD)
	remove_from_group("creature")
	collision_layer = 0
	_health_label.visible = false
	Sfx.play(&"death", global_position)
	var tween := create_tween()
	tween.tween_property(self, "_fall", 1.0, 0.9).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.tween_interval(4.0)
	tween.tween_property(_model, "scale", Vector3.ONE * 0.01, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)
	_drop_thorns.call_deferred()
	killed.emit(self)


## Jest szeroki, więc drzewo na wprost by go zatrzymało: gdy stoi w miejscu, przez chwilę idzie bokiem,
## a jeśli to nie pomoże, próbuje z drugiej strony.
func _steer(move: Vector3, speed: float, delta: float) -> Vector3:
	if speed < 0.5 or move.length_squared() < 0.01:
		_stuck = 0.0
		return move
	_around -= delta
	_stuck = _stuck + delta if Vector2(get_real_velocity().x, get_real_velocity().z).length() < speed * 0.35 else maxf(_stuck - delta * 2.0, 0.0)
	if _stuck > 0.35:
		_stuck = 0.0
		if _around > 0.0 or randf() < 0.3:
			_side = -_side
		_around = randf_range(0.7, 1.3)
	return move.rotated(Vector3.UP, 1.35 * _side) if _around > 0.0 else move


# --- Ruch -------------------------------------------------------------------------

func _animate(delta: float, move: Vector3, speed: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var look := move
	if state == State.WINDUP and player:
		look = _flat(player.global_position - global_position)
		if _timer > 0.25:  # potem cios leci tam, gdzie farmer był, więc da się odskoczyć
			_strike = _model.global_transform.affine_inverse() * (player.global_position + Vector3(0, 0.6, 0))
			_strike = _strike.limit_length(attack_range + 0.6)
	if look.length_squared() > 0.01 and pace > 0.2:
		_model.rotation.y = lerp_angle(_model.rotation.y, atan2(-look.x, -look.z), clampf(delta * 3.5, 0.0, 1.0))
	_speed = Vector2(velocity.x, velocity.z).length() if speed > 0.1 else 0.0


func _process(delta: float) -> void:
	if _model == null:
		return
	if not is_dead():
		_awake = move_toward(_awake, 0.0 if state == State.SLEEP else 1.0, delta / WAKE_TIME)
		pace = smoothstep(0.7, 1.0, _awake)
	var up := smoothstep(0.0, 1.0, _awake)
	for skin: ShaderMaterial in [_skin, _hit_skin]:
		skin.set_shader_parameter("edge_night", lerpf(MeadowLook.EDGE, EDGE_AWAKE, up))
	var stunned := state in [State.STUNNED, State.TRAPPED]
	var breath := sin(_time * 1.3)
	_top = lerpf(7.0, 7.1, up) + breath * lerpf(0.07, 0.05, up) - (0.9 if stunned else 0.0) - _fall * 4.6
	if _speed > 0.3:
		_top += absf(sin(_time * 5.0)) * 0.12
	var sway := Vector3(sin(_time * (9.0 if stunned else 0.8)), 0, cos(_time * 0.6)) * (0.18 if stunned else 0.05)
	_crown.position = Vector3(0, _top, 0) + sway
	_crown.scale = Vector3(1.0 + breath * 0.02, lerpf(1.14, 0.62, up) + breath * 0.012 - _fall * 0.25, 1.0 + breath * 0.02)
	_crown.rotation = Vector3(-_speed * 0.012 * up, 0, sway.x * 0.3 + _fall * 0.25)
	_curtain.rotation.x = lerpf(0.0, 0.95, up) * (1.0 - _fall)
	_curtain.scale.y = lerpf(1.0, 0.45, up)
	_core.position = Vector3(0, _top - lerpf(1.95, 2.35, up), 0) + sway * 0.6
	_drop.scale = Vector3.ONE * (1.0 + 0.06 * sin(_time * 2.6)) * (1.0 - 0.7 * _fall)
	for eye in _eyes:
		eye.scale.y = clampf(up * 1.6 - 0.5, 0.02, 1.0) * (0.35 if stunned else 1.0) * (1.0 - _fall * 0.98)
	_move_legs(delta, up)
	_move_arms(delta, up)
	_health_label.position.y = _top + 0.9
	_stars.position = Vector3(0, _top + 0.5, 0)
	if stunned:
		_stars.rotation.y += delta * 4.0


## Trzy nogi stawiają kroki po kolei: stopa stoi w miejscu, dopóki ciało nie odejdzie za daleko.
func _move_legs(delta: float, up: float) -> void:
	var space := _model.global_transform
	var back := space.affine_inverse()
	var lead := _flat(velocity) * 0.22
	var quick := clampf(_speed / run_speed, 0.0, 1.0)
	var stepping := _step.any(func(s: float) -> bool: return s < 1.0)
	var worst := -1
	var worst_distance := lerpf(0.9, 1.3, quick)
	for i in 3:
		var goal := _foot_goal(i, up, space) + lead
		var d := _flat(goal - _feet[i]).length()
		if _step[i] >= 1.0 and d > worst_distance:
			worst = i
			worst_distance = d
		if d > 7.0:  # przeniesiony (test, start): bez kroków przez pół mapy
			_feet[i] = goal
			_step[i] = 1.0
	if worst >= 0 and not stepping:
		_step[worst] = 0.0
		_from[worst] = _feet[worst]
	for i in 3:
		var lift := 0.0
		if _step[i] < 1.0:
			_step[i] = minf(_step[i] + delta / lerpf(0.4, 0.17, quick), 1.0)
			var s := smoothstep(0.0, 1.0, _step[i])
			_feet[i] = _from[i].lerp(_foot_goal(i, up, space) + lead, s)
			lift = sin(s * PI) * lerpf(0.7, 1.0, quick)
		var foot := back * _feet[i]
		foot.y = ANKLE + lift
		var a: float = LEGS[i]
		var out := Vector3(sin(a), 0, -cos(a))
		_bend(_legs[i], _core.position + out * lerpf(0.55, 1.15, up) + Vector3(0, -0.15, 0), foot, out)


## Miejsce stopy w świecie: we śnie nogi stoją razem jak pień, potem szeroko.
func _foot_goal(i: int, up: float, space: Transform3D) -> Vector3:
	var a: float = LEGS[i]
	return space * (Vector3(sin(a), 0, -cos(a)) * (lerpf(0.5, 2.9 if i < 2 else 2.5, up) + _fall * 0.9))


func _bend(leg: Array, hip: Vector3, foot: Vector3, out: Vector3) -> void:
	var line := foot - hip
	var d := clampf(line.length(), 0.5, THIGH + SHIN - 0.02)
	line = line.normalized()
	var along := (THIGH * THIGH - SHIN * SHIN + d * d) / (2.0 * d)
	var side := (out + Vector3.UP * 0.35 - line * (out + Vector3.UP * 0.35).dot(line)).normalized()
	var knee := hip + line * along + side * sqrt(maxf(THIGH * THIGH - along * along, 0.0))
	(leg[0] as Node3D).transform = _along(hip, knee, out)
	(leg[1] as Node3D).transform = _along(knee, hip + line * d, out)
	(leg[2] as Node3D).position = hip + line * d


## Kość wisi w dół osi -Y, od `from` do `to`.
func _along(from: Vector3, to: Vector3, out: Vector3) -> Transform3D:
	var y := (from - to).normalized()
	var x := y.cross(out)
	x = x.normalized() if x.length_squared() > 0.001 else Vector3.RIGHT
	return Transform3D(Basis(x, y, x.cross(y)), from)


# --- Wstęgi do bicia -----------------------------------------------------------------

func _move_arms(delta: float, up: float) -> void:
	for i in ARMS.size():
		var goal := _arm_pose(i, up)
		var hitting := state == State.WINDUP and _timer < 0.2 and i < 2
		var rate := clampf(delta * (16.0 if hitting else 5.0), 0.0, 1.0)
		for k in 5:
			_arms[i][k] = _arms[i][k].lerp(goal[k], rate * (1.0 if hitting else lerpf(1.0, 0.55, k / 4.0)))
	_glow_arms(delta)
	_face = move_toward(_face, 1.0 if state == State.WINDUP and _timer >= 0.2 else 0.0, delta / 0.12)
	_draw_arms(_hit_mesh, 0, 2)
	_draw_arms(_arm_mesh, 2, ARMS.size())


## Kolory bijących wstęg przechodzą w kolor oczu; świecenie na całej długości dokłada _draw_arms.
func _glow_arms(delta: float) -> void:
	var goal := 1.0 if state == State.WINDUP else 0.0
	if _tell == goal:
		return
	_tell = move_toward(_tell, goal, delta / (TELL_RISE if goal > 0.0 else TELL_FADE))
	for i in 2:
		var name_of: String = ["low", "high"][i]
		var colors: PackedColorArray = (_skin.get_shader_parameter(name_of) as PackedColorArray).duplicate()
		for part in [1, 2]:
			colors[part] = colors[part].lerp(TELL[i], _tell)
		_hit_skin.set_shader_parameter(name_of, colors)
	# Shader mnoży świecenie w dzień przez 0.12, a nocą przez 1.5 * night_boost.
	_hit_skin.set_shader_parameter("night_boost", lerpf(1.0, TELL_NIGHT / 1.5 / (TELL_DAY / 0.12), _tell))


## Pięć punktów wstęgi względem modelu.
func _arm_pose(i: int, up: float) -> PackedVector3Array:
	var side: float = ARMS[i][0]
	var size: float = ARMS[i][1]
	var phase: float = ARMS[i][2]
	var asleep := PackedVector3Array()
	var stand := PackedVector3Array()
	var angle := 0.35 + 0.5 * (i / 2)
	var d := Vector3(cos(angle) * side, 0, -sin(angle) + (0.9 if i > 1 else 0.0)).normalized()
	for p: Vector2 in [Vector2(1.2, 0.1), Vector2(2.8, -0.5), Vector2(3.3, -2.0), Vector2(3.4, -4.2), Vector2(3.25, -6.1)]:
		asleep.append(d * p.x + Vector3(0, _top + p.y, 0))
	var wave := func(k: int) -> Vector3: return Vector3(sin(_time * 1.6 + phase + k * 0.8), cos(_time * 1.3 + phase + k), sin(_time * 1.1 + phase * 2.0 + k)) * 0.1 * k
	var rest: Array = [Vector3(1.4, -0.3, -0.3), Vector3(3.6, 0.7, -1.0), Vector3(5.0, -0.4, -1.9), Vector3(5.0, -2.7, -2.8), Vector3(4.1, -4.4, -3.4)] if i < 2 \
		else [Vector3(1.1, -0.1, 0.3), Vector3(3.0, 1.9, 0.2), Vector3(5.2, 2.2, 0.0), Vector3(7.0, 1.3, -0.4), Vector3(8.2, 0.0, -0.6)]
	if state == State.WINDUP and i < 2:
		# Szeroko na boki, nie w górę: nad koroną kamera gracza ich nie widzi.
		rest = [Vector3(1.4, -0.2, 0.0), Vector3(3.2, 0.3, 0.2), Vector3(4.7, -1.0, 0.0), Vector3(5.0, -2.8, -0.6), Vector3(4.2, -4.3, -1.3)]
		if _timer < 0.2:
			var tip := _strike + Vector3(side * 0.5, -_top, 0) / size
			rest = [Vector3(1.3, -0.3, -0.6), Vector3(1.9, 0.4, -2.0), Vector3(1.6, -1.4, -3.3), Vector3(side * tip.x * 0.8 + 0.3, -_top + 2.0, tip.z * 0.9), Vector3(side * tip.x, tip.y, tip.z)]
	if state in [State.STUNNED, State.TRAPPED] or _fall > 0.0:
		rest = [Vector3(1.4, -0.4, -0.2), Vector3(2.9, -0.7, -0.8), Vector3(3.6, -2.2, -1.2), Vector3(3.8, -_top + 1.0, -1.6), Vector3(4.8, -_top + 0.3, -2.0)]
	for k in 5:
		var p: Vector3 = rest[k]
		stand.append(Vector3(p.x * side, p.y, p.z) * size + Vector3(0, _top, 0) + wave.call(k))
		stand[k].y = maxf(stand[k].y, 0.25)
		stand[k] = asleep[k].lerp(stand[k], up)
	return stand


func _draw_arms(mesh: ArrayMesh, first: int, last: int) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()
	var lit := _tell if first == 0 else 0.0
	for i in range(first, last):
		var p := _arms[i]
		var wide: float = 0.56 * float(ARMS[i][1])
		var across := Vector3(0, 0, 1)
		var from := v.size()
		var line := PackedVector3Array()
		for j in ARM_STEPS + 1:
			var t := j / float(ARM_STEPS) * 4.0
			var k := mini(int(t), 3)
			line.append(p[k].cubic_interpolate(p[k + 1], p[maxi(k - 1, 0)], p[mini(k + 2, 4)], t - k))
		for j in ARM_STEPS + 1:
			var u := j / float(ARM_STEPS)
			var dir := (line[mini(j + 1, ARM_STEPS)] - line[maxi(j - 1, 0)]).normalized()
			across = (across - dir * across.dot(dir)).normalized()
			var wide_side := across
			if first == 0 and _face > 0.0:
				wide_side = across.lerp(dir.cross(Vector3(0, 0, 1)), _face)
				wide_side = wide_side.normalized() if wide_side.length_squared() > 0.001 else across
			var normal := wide_side.cross(dir).normalized()
			if normal.dot(line[j] - Vector3(0, _top - 1.5, 0)) < 0.0:
				normal = -normal
			var w := wide * (0.6 + 0.4 * smoothstep(0.0, 0.25, u)) * (1.0 - pow(u, 4.0)) + 0.03
			for s: float in [-1.0, 0.0, 1.0]:
				v.append(line[j] + wide_side * w * s + normal * w * 0.3 * (1.0 - s * s))
				n.append((normal + wide_side * s * 0.5).normalized())
				c.append(Color(clampf(0.75 - 0.25 * u - 0.2 * absf(s), 0.0, 1.0), 0, 0, 1))
				uv.append(Vector2(2 if i % 3 == 0 else 1, 0))
				uv2.append(Vector2(lerpf(0.85 * smoothstep(0.7, 1.0, u), TELL_DAY / 0.12, lit), 0.7))
		for j in ARM_STEPS:
			for k in 2:
				var a := from + j * 3 + k
				ix.append_array([a, a + 1, a + 3, a + 1, a + 4, a + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = ix
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)


# --- Budowa --------------------------------------------------------------------------

func _build_model() -> void:
	_model = Node3D.new()
	add_child(_model)
	_body = Node3D.new()
	_model.add_child(_body)
	var parts := (load(PARTS) as PackedScene).instantiate()
	var mat := LandFlora.material("weepstalker", COLORS)
	mat.shader = MeadowLook.RIBBON
	mat.set_shader_parameter("edge_night", MeadowLook.EDGE)
	_skin = mat
	var make := func(label: String, parent: Node3D) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.name = label.capitalize()
		mi.mesh = (parts.get_node(label) as MeshInstance3D).mesh
		mi.material_override = mat
		parent.add_child(mi)
		return mi
	_crown = make.call("crown", _body)
	_curtain = make.call("curtain", _crown)
	_curtain.position.z = -1.2
	_core = make.call("body", _body)
	_drop = make.call("drop", _core)
	_drop.position = Vector3(-0.25, -2.75, -0.3)
	_eye_material = StandardMaterial3D.new()
	_eye_material.emission_enabled = true
	var ball := _sphere(1.0, 2.0)
	ball.radial_segments = 20
	ball.rings = 10
	for q: Array in EYE_SPOTS:
		var eye := MeshInstance3D.new()
		eye.mesh = ball
		eye.material_override = _eye_material
		eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var x: float = q[0]
		var holder := Node3D.new()
		holder.position = Vector3(x, q[1], -1.6 * sqrt(1.0 - pow(x / 1.9, 2.0) - pow(float(q[1]) / 1.35, 2.0)) - 0.02)
		holder.rotation = Vector3(0, -x * 0.5, q[4])
		holder.scale = Vector3(q[2], q[3], 0.09)
		_core.add_child(holder)
		var lid := Node3D.new()  # zwężanie powieki
		holder.add_child(lid)
		lid.add_child(eye)
		_eyes.append(lid)
	for i in 3:
		_legs.append([make.call("thigh", _body), make.call("shin", _body), make.call("foot", _body)])
	parts.free()
	_hit_skin = mat.duplicate()
	for pair: Array in [["HitArms", _hit_mesh, _hit_skin], ["Arms", _arm_mesh, mat]]:
		var arms := MeshInstance3D.new()
		arms.name = pair[0]
		arms.mesh = pair[1]
		arms.material_override = pair[2]
		arms.custom_aabb = AABB(Vector3(-10, 0, -10), Vector3(20, 15, 20))
		_body.add_child(arms)
	_build_labels()
	for i in 3:
		_feet.append(_foot_goal(i, 0.0, global_transform))
		_from.append(_feet[i])
	for i in ARMS.size():
		_arms.append(_arm_pose(i, 0.0))

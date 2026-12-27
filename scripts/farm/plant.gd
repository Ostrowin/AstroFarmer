class_name Plant
extends StaticBody3D
## Pojedyncza posadzona roślina. Rośnie o etap co `cycles_per_stage` cykli,
## jeśli dostała wodę (gdy jej potrzebuje).

const COLLISION_LAYER_PLANTS := 4  # warstwa 3 "plants"
const SNAP_RANGE := 2.0
const WATCH_RANGE := 5.0
const SNAP_COOLDOWN := 1.6
const PUFF_RANGE := 1.7
const PUFF_COOLDOWN := 3.0
## Nowy Boomshroom rozchyla kapelusz, gdy gracz podchodzi: od tej odległości aż do PUFF_RANGE.
const HEAT_RANGE := 5.0
## Przy takim żarze słychać rozchylanie (raz na podejście).
const HEAT_SOUND := 0.3

var data: PlantData
var stage := 0
## Cykle spędzone w bieżącym etapie.
var progress := 0
var watered := false
## Obgryziona w ostatnim najeździe (do końca cyklu, dla podpowiedzi).
var bitten := false
## Mutacja (klucz z PlantVisuals.MUTATIONS) albo &"". Losowana przy dojrzewaniu.
var mutation: StringName = &""
## Dostała nawóz: większa szansa na mutację.
var fertilized := false
## Dostała Bone Meal: do zbioru rośnie dwa razy szybciej (dwa kroki wzrostu na cykl).
var bone_fed := false

const MUTATION_CHANCE := 0.12
const MUTATION_CHANCE_FERTILIZED := 0.3
## Spragniona roślina pochyla się o tyle (rad) i kołysze słabiej.
const DROOP_ANGLE := 0.2
## Snapper: o ile korona wychyla się w stronę gracza (rad) i o ile szarpie w dół przy chwycie (m).
const CROWN_TILT := 0.35
const CROWN_LUNGE := 0.12
const SOIL_SHADER := preload("res://art/materials/plant_soil.gdshader")
const RIPE_SHADER := preload("res://art/materials/plant_ripe.gdshader")

## Wspólne materiały: krążek ziemi i nakładka dojrzałej rośliny (stan każdej rośliny w parametrach egzemplarza).
static var _soil_mat: ShaderMaterial
static var _ripe_mat: ShaderMaterial

var _model: Node3D
var _soil: MeshInstance3D
var _drop: MeshInstance3D
var _bone_dust: MeshInstance3D
var _time := 0.0
var _snap_cooldown := 0.0
## Małe animacje: kołysanie, pulsujące świecenie, falujący kapelusz, krążące krople.
var _phase := 0.0
var _stage_node: Node3D
var _head: Node3D
var _jaw_top: Node3D
var _jaw_bottom: Node3D
## Zawiasy pazurów korony Snappera (Claw0..5) i spoczynkowe położenie korony (Head).
var _claws: Array[Node3D] = []
var _head_base := Vector3.ZERO
var _cap_scale := Vector3.ONE
## Nowy wygląd (CropLook): części modelu, których stan idzie do shadera, i światło mutacji Glowing.
var _crop: Array[MeshInstance3D] = []
var _crop_dry := -1.0
var _night_light: OmniLight3D
## 0 spokój, 1 tuż przed wybuchem (tylko wygląd; o wybuchu decyduje odległość i _snap_cooldown).
var _heat := 0.0
var _heat_heard := false
var _cap: Node3D
var _orbs: Node3D
var _orbs_base_y := 0.0
## [materiał (kopia tej rośliny), bazowa jasność]
var _glow: Array = []
## 0..1: jak bardzo roślina opadła z pragnienia (płynnie dochodzi do stanu).
var _droop := 0.0
## Animacje parametrów gleby (wet, cracks, ripe); przy pierwszym ustawieniu bez animacji.
var _soil_tweens := {}
var _soil_ready := false


func setup(plant_data: PlantData, start_stage := 0, start_progress := 0, is_watered := false) -> void:
	data = plant_data
	stage = clampi(start_stage, 0, data.last_stage())
	progress = start_progress
	watered = is_watered
	name = "%s_%d" % [data.id, get_instance_id()]


func _ready() -> void:
	collision_layer = COLLISION_LAYER_PLANTS
	collision_mask = 0
	var shape := CylinderShape3D.new()
	shape.radius = 0.4
	shape.height = 1.2
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.6
	add_child(collision)

	_soil = MeshInstance3D.new()
	_dress_soil()
	_soil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_soil.set_meta("no_outline", true)
	add_child(_soil)

	_drop = MeshInstance3D.new()
	var drop_mesh := SphereMesh.new()
	drop_mesh.radius = 0.08
	drop_mesh.height = 0.2
	drop_mesh.radial_segments = 8
	drop_mesh.rings = 4
	_drop.mesh = drop_mesh
	_drop.material_override = PlantVisuals.material(Color(0.3, 0.7, 1.0), 1.0)
	_drop.set_meta("no_outline", true)
	add_child(_drop)

	_rebuild_model()
	_soil.set_instance_shader_parameter(&"phase", _phase / TAU)
	_droop = 1.0 if is_thirsty() else 0.0
	_update_status_visuals()
	_soil_ready = true


func _process(delta: float) -> void:
	_time += delta
	if _drop.visible:
		_drop.position.y = 1.05 + sin(_time * 3.0) * 0.06
	_animate(delta)
	if data.shape == PlantData.Shape.SNAPPER and is_ripe():
		_update_snapper(delta)
	elif data.shape == PlantData.Shape.MUSHROOM and is_ripe():
		_update_boomshroom(delta)


## Kołysanie na wietrze (każda roślina we własnym rytmie) i animacje gatunków.
func _animate(delta: float) -> void:
	var t := _time + _phase
	# Pragnienie: roślina powoli opada i kołysze się słabiej; po podlaniu się podnosi.
	_droop = move_toward(_droop, 1.0 if is_thirsty() else 0.0, delta * 0.7)
	if _stage_node:
		var amp := (0.035 if is_ripe() else 0.06) * (1.0 - _droop * 0.6)
		_stage_node.rotation.x = sin(t * 1.3) * amp + (_droop * DROOP_ANGLE if _crop.is_empty() else 0.0)
		_stage_node.rotation.z = cos(t * 1.05) * amp * 0.7
	if not _crop.is_empty() and _crop_dry != _droop:
		_crop_dry = _droop
		_set_crop(&"dry", _droop)
	if _night_light:
		_night_light.light_energy = CropLook.NIGHT_LIGHT * GameState.night_amount(GameState.time_of_day)
		_night_light.visible = _night_light.light_energy > 0.01
	# Nocne rośliny (Moonpetal) świecą tylko po zmroku.
	var night_scale := 0.1 + 0.9 * GameState.night_amount(GameState.time_of_day) if data.night_glow else 1.0
	for entry: Array in _glow:
		(entry[0] as BaseMaterial3D).emission_energy_multiplier = float(entry[1]) * (0.75 + 0.35 * sin(t * 2.2)) * night_scale
	if _cap:
		_cap.rotation.z = sin(t * 1.7) * 0.06
		_cap.rotation.x = cos(t * 1.4) * 0.04
	if _orbs:
		_orbs.rotate_y(delta * 0.9)
		_orbs.position.y = _orbs_base_y + sin(t * 1.6) * 0.04
	# Paszcza Snappera "oddycha", kiedy nie kłapie.
	if _jaw_top and _jaw_bottom and _snap_cooldown < SNAP_COOLDOWN - 0.65:
		var open := PlantVisuals.JAW_OPEN + sin(t * 2.4) * 0.07
		_jaw_top.rotation.x = open
		_jaw_bottom.rotation.x = -open
	# Korona Snappera: pazury oddychają falą dookoła korony, kiedy nie chwyta.
	if not _claws.is_empty() and _snap_cooldown < SNAP_COOLDOWN - 0.65:
		for i in _claws.size():
			_claws[i].rotation.z = PlantVisuals.CLAW_OPEN + sin(t * 2.4 + i * 1.05) * 0.06


# --- Stan --------------------------------------------------------------------

func is_ripe() -> bool:
	return stage >= data.last_stage()


func is_thirsty() -> bool:
	return data.needs_water and not watered and not is_ripe()


## Tekst do podpowiedzi, gdy gracz celuje w roślinę.
## Nazwa z mutacją, np. "Golden Voidberry".
func display_name() -> String:
	if mutation == &"":
		return data.display_name
	return "%s %s" % [PlantVisuals.MUTATIONS[mutation]["name"], data.display_name]


## Warunek sąsiada (PlantData.needs_near / avoid_near): w promieniu near_radius rośnie wymagany gatunek
## i nie rośnie unikany.
func near_ok() -> bool:
	if data.needs_near != &"" and not _has_neighbor(data.needs_near):
		return false
	if data.avoid_near != &"" and _has_neighbor(data.avoid_near):
		return false
	return true


func _has_neighbor(id: StringName) -> bool:
	var parent := get_parent()
	if parent == null:
		return false
	for other in parent.get_children():
		if other != self and other is Plant and (other as Plant).data.id == id \
				and (other as Plant).global_position.distance_to(global_position) <= data.near_radius:
			return true
	return false


## Co nie gra z sąsiadami (do statusu i raportu cyklu), "" = w porządku.
func near_problem() -> String:
	if data.needs_near != &"" and not _has_neighbor(data.needs_near):
		return "needs %s nearby" % PlantCatalog.get_plant(data.needs_near).display_name
	if data.avoid_near != &"" and _has_neighbor(data.avoid_near):
		return "too warm: %s nearby" % PlantCatalog.get_plant(data.avoid_near).display_name
	return ""


## Nasiono-zagadka czeka na specjalną wodę (etap 0).
func needs_sprout_item() -> bool:
	return data.sprout_item != &"" and stage == 0


func status_text() -> String:
	if is_ripe():
		return "%s · ready" % display_name()
	var parts := ["%s %d/%d" % [display_name(), stage + 1, data.stages]]
	if bitten:
		parts.append("bitten")
	if not near_ok():
		parts.append(near_problem())
	if is_thirsty() and needs_sprout_item():
		parts.append("needs Misty Water")
	elif is_thirsty():
		parts.append("thirsty")
	if bone_fed:
		parts.append("Bone Meal")
	return " · ".join(parts)


func water() -> bool:
	if not data.needs_water or watered or is_ripe():
		return false
	watered = true
	_update_status_visuals()
	return true


## Wywoływane raz na cykl. Zwraca linię raportu albo "".
func advance_cycle() -> String:
	bitten = false
	if is_ripe():
		watered = false
		_update_status_visuals()
		return ""
	if data.needs_water and not watered:
		if needs_sprout_item():
			return "%s: needs Misty Water" % data.display_name
		return "%s: thirsty" % data.display_name
	watered = false
	if not near_ok():
		_update_status_visuals()
		return "%s: %s" % [data.display_name, near_problem()]
	var report := _grow_step()
	if bone_fed and not is_ripe():
		var again := _grow_step()
		if again != "":
			report = again
	_update_status_visuals()
	return report


## Nawóz: natychmiast +1 cykl wzrostu, bez względu na wodę.
func fertilize() -> bool:
	if is_ripe() or needs_sprout_item() or not near_ok():
		return false
	fertilized = true
	_grow_step()
	_update_status_visuals()
	return true


## Bone Meal (z kości od Bonepickera): do zbioru dwa kroki wzrostu na cykl. Nie łączy się sam ze sobą.
func feed_bone_meal() -> bool:
	if is_ripe() or needs_sprout_item() or bone_fed:
		return false
	bone_fed = true
	_update_status_visuals()
	return true


## Najazd: roślina traci etapy wzrostu.
func damage(stages_lost: int) -> void:
	stage = maxi(0, stage - stages_lost)
	progress = 0
	bitten = true
	_rebuild_model()
	_update_status_visuals()
	if _model:
		_model.scale = Vector3(1.3, 0.6, 1.3)
		create_tween().tween_property(_model, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _grow_step() -> String:
	progress += 1
	if progress < data.cycles_per_stage:
		return ""
	progress = 0
	stage += 1
	if is_ripe() and not data.is_tool and mutation == &"":
		if randf() < (MUTATION_CHANCE_FERTILIZED if fertilized else MUTATION_CHANCE):
			mutation = PlantVisuals.MUTATIONS.keys().pick_random()
	_rebuild_model()
	bounce()
	if not is_ripe():
		return ""
	if mutation != &"":
		return "Mutation! %s (%s)" % [display_name(), PlantVisuals.MUTATIONS[mutation]["desc"]]
	return "%s ready" % data.display_name


func to_dict() -> Dictionary:
	return {
		"id": String(data.id),
		"x": global_position.x, "y": global_position.y, "z": global_position.z,
		"stage": stage, "progress": progress, "watered": watered,
		"mutation": String(mutation), "fertilized": fertilized, "bone_fed": bone_fed,
	}


# --- Wygląd ------------------------------------------------------------------

func bounce() -> void:
	if _model == null:
		return
	_model.scale = Vector3.ONE * 0.6
	var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_model, "scale", Vector3.ONE, 0.45)


## Przełączenie wyglądu farmy (FarmLook): ten sam stan rośliny, inny model i ziemia.
func refresh_look() -> void:
	_rebuild_model()
	_dress_soil()
	_update_status_visuals()


func _dress_soil() -> void:
	if CropLook.has(data.id):
		_soil.mesh = CropLook.soil_mesh()
		_soil.material_override = null
		_soil.position.y = 0.0
	else:
		var disc := CylinderMesh.new()
		disc.top_radius = 0.38
		disc.bottom_radius = 0.42
		disc.height = 0.04
		disc.radial_segments = 10
		_soil.mesh = disc
		_soil.material_override = _soil_material()
		_soil.position.y = 0.02
	if _bone_dust:
		_bone_dust.position.y = _dust_height()


## Kopczyk nowego wyglądu jest wyższy od starego krążka.
func _dust_height() -> float:
	return 0.066 if CropLook.has(data.id) else 0.046


func _set_crop(param: StringName, value: float) -> void:
	for mi in _crop:
		mi.set_instance_shader_parameter(param, value)


func _rebuild_model() -> void:
	if _model:
		_model.queue_free()
	if _phase == 0.0:
		_phase = randf() * TAU
	var fresh := CropLook.has(data.id)
	_model = CropLook.build(data, stage, mutation, _phase / TAU) if fresh else PlantVisuals.build(data, stage, mutation)
	add_child(_model)
	_crop.clear()
	if fresh:
		_crop.assign(_model.get_node("Stage").get_children())
	_crop_dry = -1.0
	_heat = 0.0
	_night_light = _model.get_node_or_null("NightLight") as OmniLight3D
	_stage_node = _model.get_node_or_null("Stage") as Node3D
	_head = _model.find_child("Head", true, false) as Node3D
	_jaw_top = _model.find_child("JawTop", true, false) as Node3D
	_jaw_bottom = _model.find_child("JawBottom", true, false) as Node3D
	_head_base = _head.position if _head else Vector3.ZERO
	_claws.clear()
	for i in 6:
		var claw := _model.find_child("Claw%d" % i, true, false) as Node3D
		if claw:
			_claws.append(claw)
	_cap = _model.find_child("Cap", true, false) as Node3D
	_cap_scale = _cap.scale if _cap else Vector3.ONE
	_orbs = _model.find_child("Orbs", true, false) as Node3D
	_orbs_base_y = _orbs.position.y if _orbs else 0.0
	_glow = _collect_glow(_model)


## Świecące materiały modelu jako kopie tylko dla tej rośliny (pulsują we własnym rytmie).
static func _collect_glow(model: Node) -> Array:
	var result: Array = []
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		for i in mesh_instance.mesh.get_surface_count():
			var source := mesh_instance.get_active_material(i) as BaseMaterial3D
			if source == null or not source.emission_enabled:
				continue
			var copy := source.duplicate() as BaseMaterial3D
			mesh_instance.set_surface_override_material(i, copy)
			result.append([copy, copy.emission_energy_multiplier])
	return result


func _update_status_visuals() -> void:
	if _soil == null:
		return
	var wet := watered or not data.needs_water
	# Woda wsiąka szybko, wysycha wolniej (od brzegu do łodygi).
	_set_soil(&"wet", 1.0 if wet else 0.0, 0.9 if wet else 1.6)
	_set_soil(&"cracks", 1.0 if is_thirsty() else 0.0, 0.6)
	_set_soil(&"ripe", 1.0 if is_ripe() else 0.0, 0.5)
	_apply_ripe_overlay()
	_drop.visible = is_thirsty()
	# Bone Meal: jasny pył kości rozsypany na ziemi wokół łodygi.
	if bone_fed and _bone_dust == null:
		_bone_dust = MeshInstance3D.new()
		var dust := CylinderMesh.new()
		dust.top_radius = 0.3
		dust.bottom_radius = 0.33
		dust.height = 0.012
		dust.radial_segments = 12
		_bone_dust.mesh = dust
		_bone_dust.material_override = PlantVisuals.material(Color(0.6, 0.56, 0.48))
		_bone_dust.position.y = _dust_height()
		_bone_dust.set_meta("no_outline", true)
		add_child(_bone_dust)
	if _bone_dust:
		_bone_dust.visible = bone_fed


## Parametr krążka ziemi (plant_soil.gdshader): płynnie przez `seconds`, a przy budowie rośliny od razu.
func _set_soil(param: StringName, target: float, seconds: float) -> void:
	var tween: Tween = _soil_tweens.get(param)
	if tween and tween.is_valid():
		tween.kill()
	var current = _soil.get_instance_shader_parameter(param)
	if not _soil_ready or current == null or is_equal_approx(float(current), target) or not is_inside_tree():
		_soil.set_instance_shader_parameter(param, target)
		return
	tween = create_tween()
	tween.tween_method(func(v: float) -> void: _soil.set_instance_shader_parameter(param, v), float(current), target, seconds)
	_soil_tweens[param] = tween


## Dojrzała roślina: nakładka z ciepłą, pulsującą krawędzią na wszystkich częściach modelu. Outline zakłada
## obwódkę zamiast niej i potem przywraca to, co jest w metadanej "overlay". Nowy wygląd ma tę krawędź we własnym shaderze.
func _apply_ripe_overlay() -> void:
	if _model == null or not _crop.is_empty():
		return
	var overlay: Material = _ripe_material() if is_ripe() else null
	for node in _model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		mi.set_meta(&"overlay", overlay)
		mi.material_overlay = overlay
		if overlay:
			mi.set_instance_shader_parameter(&"phase", _phase / TAU)


static func _soil_material() -> ShaderMaterial:
	if _soil_mat == null:
		_soil_mat = ShaderMaterial.new()
		_soil_mat.shader = SOIL_SHADER
	return _soil_mat


static func _ripe_material() -> ShaderMaterial:
	if _ripe_mat == null:
		_ripe_mat = ShaderMaterial.new()
		_ripe_mat.shader = RIPE_SHADER
	return _ripe_mat


## Dojrzały Snapper śledzi gracza i chwyta, gdy ten podejdzie za blisko. Korona pazurów wychyla się w stronę
## gracza jak wahadło (okrągłej korony nie ma sensu obracać); zapasowy model z prymitywów obraca głowę.
func _update_snapper(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var head := _head
	if player == null or head == null:
		return
	var distance := player.global_position.distance_to(global_position)
	var local := global_transform.basis.inverse() * (player.global_position - head.global_position)
	if not _claws.is_empty() or not _crop.is_empty():
		var lean := Vector2(local.x, local.z).normalized() * CROWN_TILT if distance < WATCH_RANGE else Vector2.ZERO
		var k := clampf(delta * 4.0, 0.0, 1.0)
		head.rotation.x = lerpf(head.rotation.x, -lean.y, k)
		head.rotation.z = lerpf(head.rotation.z, lean.x, k)
	elif distance < WATCH_RANGE:
		head.rotation.y = lerp_angle(head.rotation.y, atan2(-local.x, -local.z), clampf(delta * 5.0, 0.0, 1.0))
	_snap_cooldown -= delta
	if _snap_cooldown <= 0.0 and distance < SNAP_RANGE:
		_snap()


## Dojrzały Boomshroom: gdy ktoś podejdzie za blisko, puff! Odrzut i chmura zarodników.
func _update_boomshroom(delta: float) -> void:
	_snap_cooldown -= delta
	if not _crop.is_empty() and _cap:
		_update_heat(delta)
	if _snap_cooldown > 0.0:
		return
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null or player.global_position.distance_to(global_position) > PUFF_RANGE:
		return
	_snap_cooldown = PUFF_COOLDOWN
	puff()
	player.knockback(global_position, 9.0)


## Żar rośnie z bliskością gracza, a po wybuchu wraca w miarę, jak roślina jest znów gotowa.
func _update_heat(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var target := 0.0
	if player:
		target = 1.0 - clampf((player.global_position.distance_to(global_position) - PUFF_RANGE) / (HEAT_RANGE - PUFF_RANGE), 0.0, 1.0)
		target *= 1.0 - clampf(_snap_cooldown / PUFF_COOLDOWN, 0.0, 1.0)
	if is_equal_approx(_heat, target):
		return
	_heat = move_toward(_heat, target, delta * 6.0)
	_set_crop(&"heat", _heat)
	if _heat > HEAT_SOUND and not _heat_heard:
		_heat_heard = true
		Sfx.play(&"snap", global_position)
	elif _heat < 0.05:
		_heat_heard = false


func puff() -> void:
	Sfx.play(&"boom", global_position)
	Effects.burst(get_parent(), global_position + Vector3(0, 0.8, 0), data.accent_color.lightened(0.3), 30)
	# Nowy Cluster Shroom nie ma kapelusza: przysiada cała kępa.
	var cap := _cap if _cap or _crop.is_empty() else _stage_node
	if cap == null:
		return
	var rest := _cap_scale if _cap else _puff_rest()
	var tween := create_tween()
	tween.tween_property(cap, "scale", rest * Vector3(1.35, 0.6, 1.35), 0.08)
	tween.tween_property(cap, "scale", rest, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _puff_rest() -> Vector3:
	return Vector3.ONE * (CropLook.GIANT_SCALE if mutation == &"giant" else 1.0)


func _snap() -> void:
	_snap_cooldown = SNAP_COOLDOWN
	if not _claws.is_empty() or not _crop.is_empty():
		_snap_claws()
		return
	var top := _jaw_top
	var bottom := _jaw_bottom
	if top == null or bottom == null:
		return
	Sfx.play(&"snap", global_position)
	var tween := create_tween().set_parallel()
	tween.tween_property(top, "rotation:x", 0.05, 0.07)
	tween.tween_property(bottom, "rotation:x", -0.05, 0.07)
	tween.chain().tween_interval(0.15)
	tween.chain().tween_property(top, "rotation:x", PlantVisuals.JAW_OPEN, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(bottom, "rotation:x", -PlantVisuals.JAW_OPEN, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Chwyt korony: pazury zamykają się w klatkę, a korona szarpie w dół; potem wszystko wraca sprężyście.
func _snap_claws() -> void:
	Sfx.play(&"snap", global_position)
	var tween := create_tween().set_parallel()
	for claw in _claws:
		tween.tween_property(claw, "rotation:z", 0.0, 0.07)
	if not _crop.is_empty():
		tween.tween_method(func(v: float) -> void: _set_crop(&"claw_open", v), PlantVisuals.CLAW_OPEN, 0.0, 0.07)
	if _head:
		tween.tween_property(_head, "position:y", _head_base.y - CROWN_LUNGE, 0.07)
	tween.chain().tween_interval(0.15)
	tween.chain()
	for claw in _claws:
		tween.tween_property(claw, "rotation:z", PlantVisuals.CLAW_OPEN, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if not _crop.is_empty():
		tween.tween_method(func(v: float) -> void: _set_crop(&"claw_open", v), 0.0, PlantVisuals.CLAW_OPEN, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if _head:
		tween.tween_property(_head, "position:y", _head_base.y, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

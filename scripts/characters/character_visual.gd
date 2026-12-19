class_name CharacterVisual
extends Node
## Wygląd postaci: jedyne miejsce, przez które gra steruje modelem postaci albo stwora.
## Kontrakt modeli: docs/Postacie_kontrakt.md.
##
## Gra mówi, co się dzieje (stan ruchu i prędkość, akcja, siedzenie), a komponent wybiera animacje.
## O kości pyta się nazwą z profilu humanoida Godota (`Chest`, `LeftUpperLeg`); model ze starymi
## nazwami podaje mapę `bones`. O punkty zaczepienia pyta się nazwą gniazda (`HandR` = węzeł `Socket_HandR`).
##
## Konfigurację (stany, akcje, poza siedząca) ustawia klasa postaci w _init() przed setup(),
## np. PlayerAnimator dla farmera.
##
## Drzewo animacji (AnimationTree "AnimationTree", dziecko modelu):
##   stany -> "loco" (przejście z przenikaniem) -> "speed" (skala czasu) -> akcje po kolei -> wyjście.
## Stan to węzeł klipu o nazwie stanu (klip z `clips`, domyślnie ta sama nazwa). Cykle kroku z `sync` mają
## między klipem a "loco" węzeł "seek_<stan>": przejście między nimi zaczyna nowy klip w tej samej fazie kroku
## (lewa stopa z przodu w tym samym momencie), więc nogi nie przeskakują.
## Akcja to OneShot o nazwie akcji z klipem "<akcja>_clip", nakładany tylko na swoje kości.
##
## Ruch po animacji (modyfikatory szkieletu, w tej kolejności, każdy włączany konfiguracją):
##   warstwy ciała (BodyLayers, `layers`: pochylenie z przyspieszenia, oddech, przysiad po lądowaniu),
##   stopy na terenie (FootPlanter, `foot_ik`: teren, długość kroku, stopy w miejscu),
##   patrzenie (LookAtModifier3D na kościach z `look`),
##   kości sprężyste (SpringBoneSimulator3D, łańcuchy z `springs`: plecak, kapelusz, rurka).
## Godot po każdej klatce przywraca kościom pozę z animacji: pozę po modyfikatorach widać w sygnale
## Skeleton3D.skeleton_updated i w BoneAttachment3D (gniazda), a poprawki nie nawarstwiają się z klatki na klatkę.

## Górna połowa ciała w nazwach profilu (np. strzał w biegu). Kości, których model nie ma, są pomijane.
const UPPER_BODY: Array[StringName] = [&"UpperChest", &"Chest", &"LeftShoulder", &"RightShoulder",
	&"LeftUpperArm", &"RightUpperArm", &"LeftLowerArm", &"RightLowerArm", &"LeftHand", &"RightHand"]
const SOCKET_PREFIX := "Socket_"

# --- konfiguracja (przed setup) ---
## Stany ruchu; pierwszy jest stanem początkowym. Każdy to klip o tej samej nazwie albo z `clips`.
var states: Array[StringName] = [&"Idle"]
## Stan -> nazwa klipu, gdy różna od nazwy stanu (np. Run -> Jog_Fwd z biblioteki UAL).
var clips := {}
## Stany z kilku klipów mieszanych po kierunku ruchu (AnimationNodeBlendSpace2D, klipy w tej samej fazie):
## stan -> {klip: kierunek} (x = w lewo, y = w przód, względem modelu). Kierunek ustawia set_direction().
var spaces := {}
## Stany, których klipy są zapętlane przy setup().
var looped: Array[StringName] = [&"Idle"]
## Czas przenikania między stanami (s); `xfade_to`: inny czas przy wejściu w dany stan.
var xfade := 0.15
var xfade_to := {}
## Cykle kroku: stan -> faza (0..1), w której lewa stopa jest najdalej z przodu. Przejścia między nimi
## zachowują fazę kroku.
var sync := {}
## Stan siedzenia (klip, np. jazda traktorem); pusty = poza siedząca z `seat_pose` przy wyłączonych animacjach.
var seat_state: StringName = &""
## Warstwy ciała (BodyLayers): null = wyłączone, słownik = włączone (klucze jak pola BodyLayers, np. lean_gain).
var layers: Variant = null
## Akcje nakładane na część ciała: nazwa -> {clip, bones (nazwy z profilu), fadein, fadeout, hold (opcjonalnie)}.
## hold: klip trzymany na tych samych kościach pod akcją (set_hold), np. poza z pistoletem między strzałami:
## bez niego kolejny strzał zaczynałby się za każdym razem od opuszczonych rąk.
var actions := {}
## Nazwa z profilu -> nazwa kości w modelu. Pusta, gdy model ma nazwy z profilu (kontrakt).
var bones := {}
## Poza siedząca: [kość, kość-dziecko (koniec), kąt w stopniach, cel "forward" albo "down"], nazwy z profilu.
var seat_pose := []
## Biblioteki animacji dołączane do modelu (np. Quaternius UAL): nazwa biblioteki -> AnimationLibrary
## ("" = domyślna, klipy bez przedrostka). Model bez AnimationPlayer dostaje nowy.
var libraries := {}
## Stopy na terenie: null = wyłączone, słownik = włączone (klucze opcjonalne: mask, ray_up, ray_down,
## max_drop, smooth).
var foot_ik: Variant = null
## Patrzenie: null = wyłączone. bones: [[kość z profilu, udział]] od dołu (np. szyja 0,4, głowa 1),
## yaw i pitch: największy obrót w każdą stronę w stopniach, duration: czas dojścia do nowego celu (s).
var look: Variant = null
## Łańcuchy sprężyste: [{root, end, stiffness, drag, gravity, radius}] (kości Spring_* z kontraktu).
var springs: Array = []

# --- stan ---
var state: StringName = &""
var tree: AnimationTree
## Siedzi (pojazd, maszyna): drzewo animacji wyłączone, kości ustawione w pozę siedzącą.
var seated := false
var model: Node
var foot_planter: FootPlanter
var body_layers: BodyLayers
var spring_sim: SpringBoneSimulator3D
var look_modifiers: Array[LookAtModifier3D] = []
var _skeleton: Skeleton3D
var _player: AnimationPlayer
var _loco: AnimationNodeTransition
var _seat_lift := 0.0
## Pozy trzymane pod akcjami: akcja -> [waga, cel].
var _holds := {}
var _look_target: Node3D
var _look_weight := 0.0
var _look_goal := 0.0


## Buduje drzewo animacji dla modelu. Zwraca false, jeśli model nie ma animacji.
func setup(target: Node) -> bool:
	model = target
	var players := model.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty() and not libraries.is_empty():
		var created := AnimationPlayer.new()
		created.name = "AnimationPlayer"
		model.add_child(created)
		players = [created]
	if players.is_empty():
		return false
	var animation_player := players[0] as AnimationPlayer
	_player = animation_player
	for library_name: StringName in libraries:
		if not animation_player.has_animation_library(library_name):
			animation_player.add_animation_library(library_name, libraries[library_name])
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	_skeleton = skeletons[0] as Skeleton3D if not skeletons.is_empty() else null
	for state_name in looped:
		for clip_name: StringName in _clips_of(state_name):
			if animation_player.has_animation(clip_name):
				animation_player.get_animation(clip_name).loop_mode = Animation.LOOP_LINEAR

	var loco := AnimationNodeTransition.new()
	loco.xfade_time = xfade
	# Przenikanie wolno-szybko-wolno zamiast liniowego: bez szarpnięcia na początku i końcu przejścia.
	var ease := Curve.new()
	ease.add_point(Vector2(0, 0), 0.0, 0.0)
	ease.add_point(Vector2(1, 1), 0.0, 0.0)
	loco.xfade_curve = ease
	_loco = loco
	var blend := AnimationNodeBlendTree.new()
	for i in states.size():
		loco.add_input(String(states[i]))
		if spaces.has(states[i]):
			var space := AnimationNodeBlendSpace2D.new()
			space.sync = true  # klipy idą razem, więc przy zmianie kierunku zostają w tej samej fazie kroku
			space.min_space = Vector2(-1.1, -1.1)
			space.max_space = Vector2(1.1, 1.1)
			for clip_name: StringName in spaces[states[i]]:
				var point := AnimationNodeAnimation.new()
				point.animation = clip_name
				space.add_blend_point(point, (spaces[states[i]][clip_name] as Vector2).normalized(), -1, StringName(String(clip_name).get_file()))
			blend.add_node(states[i], space, Vector2(0, i * 120))
		else:
			var clip := AnimationNodeAnimation.new()
			clip.animation = clip_of(states[i])
			blend.add_node(states[i], clip, Vector2(0, i * 120))
	blend.add_node(&"loco", loco, Vector2(400, 200))
	for i in states.size():
		if sync.has(states[i]):
			# Bez resetu przy wejściu: początek klipu ustawia seek_<stan> (faza kroku), nie przejście.
			loco.set_input_reset(i, false)
			var seek_node := StringName("seek_%s" % states[i])
			blend.add_node(seek_node, AnimationNodeTimeSeek.new(), Vector2(200, i * 120))
			blend.connect_node(seek_node, 0, states[i])
			blend.connect_node(&"loco", i, seek_node)
		else:
			blend.connect_node(&"loco", i, states[i])

	var speed := AnimationNodeTimeScale.new()
	blend.add_node(&"speed", speed, Vector2(500, 200))
	blend.connect_node(&"speed", 0, &"loco")

	var last := &"speed"
	var column := 0
	for action_name: StringName in actions:
		var spec: Dictionary = actions[action_name]
		var shot := AnimationNodeOneShot.new()
		shot.fadein_time = spec.get("fadein", 0.03)
		shot.fadeout_time = spec.get("fadeout", 0.12)
		var filter: Array = spec.get("bones", [])
		if not filter.is_empty():
			shot.filter_enabled = true
			for path in _bone_paths(filter, spec["clip"]):
				shot.set_filter_path(path, true)
		var action_clip := AnimationNodeAnimation.new()
		action_clip.animation = spec["clip"]
		var clip_node := StringName("%s_clip" % action_name)
		if spec.has("hold"):
			var hold := AnimationNodeBlend2.new()
			hold.filter_enabled = not filter.is_empty()
			for path in _bone_paths(filter, spec["hold"]):
				hold.set_filter_path(path, true)
			var hold_clip := AnimationNodeAnimation.new()
			hold_clip.animation = spec["hold"]
			var hold_name := StringName("%s_hold" % action_name)
			var hold_clip_name := StringName("%s_hold_clip" % action_name)
			blend.add_node(hold_clip_name, hold_clip, Vector2(400 + column * 400, 500))
			blend.add_node(hold_name, hold, Vector2(600 + column * 400, 300))
			blend.connect_node(hold_name, 0, last)
			blend.connect_node(hold_name, 1, hold_clip_name)
			last = hold_name
			_holds[action_name] = [0.0, 0.0]
		blend.add_node(clip_node, action_clip, Vector2(500 + column * 400, 400))
		blend.add_node(action_name, shot, Vector2(700 + column * 400, 200))
		blend.connect_node(action_name, 0, last)
		blend.connect_node(action_name, 1, clip_node)
		last = action_name
		column += 1
	blend.connect_node(&"output", 0, last)

	tree = AnimationTree.new()
	tree.name = "AnimationTree"
	tree.tree_root = blend
	model.add_child(tree)
	tree.anim_player = tree.get_path_to(animation_player)
	tree.active = true
	for state_name: StringName in spaces:
		set_direction(state_name, Vector2(0, 1))
	_transition(states[0])
	if _skeleton:
		_build_modifiers()
	return true


func _build_modifiers() -> void:
	if layers != null:
		body_layers = BodyLayers.new()
		body_layers.name = "BodyLayers"
		for key: String in layers:
			body_layers.set(key, layers[key])
		_skeleton.add_child(body_layers)
		body_layers.setup_bones(_skeleton, bone(&"Hips"), [bone(&"Spine"), bone(&"Chest"), bone(&"UpperChest")],
			[0.3, 0.35, 0.35], [bone(&"LeftShoulder"), bone(&"RightShoulder")], [bone(&"LeftHand"), bone(&"RightHand")])
	if foot_ik != null:
		foot_planter = FootPlanter.new()
		foot_planter.name = "FootPlanter"
		foot_planter.collision_mask = foot_ik.get("mask", 1)
		foot_planter.ray_up = foot_ik.get("ray_up", 0.5)
		foot_planter.ray_down = foot_ik.get("ray_down", 0.7)
		foot_planter.max_drop = foot_ik.get("max_drop", 0.35)
		foot_planter.smooth = foot_ik.get("smooth", 14.0)
		var body := _body()
		if body:
			foot_planter.exclude = [body.get_rid()]
		_skeleton.add_child(foot_planter)
		var legs := []
		for side in ["Left", "Right"]:
			legs.append([bone(StringName(side + "UpperLeg")), bone(StringName(side + "LowerLeg")), bone(StringName(side + "Foot"))])
		foot_planter.setup_legs(_skeleton, bone(&"Hips"), legs)
		for key: String in foot_ik:
			if key in ["step_distance", "step_angle", "step_time", "step_height", "swing_height"]:
				foot_planter.set(key, foot_ik[key])
		if body_layers:
			body_layers.planter = foot_planter
	if look != null:
		_look_target = Node3D.new()
		_look_target.name = "LookTarget"
		_look_target.top_level = true
		model.add_child(_look_target)
		for entry: Array in look.get("bones", [[&"Head", 1.0]]):
			var modifier := LookAtModifier3D.new()
			modifier.name = "Look%s" % entry[0]
			_skeleton.add_child(modifier)
			modifier.bone_name = bone_name(entry[0])
			modifier.forward_axis = SkeletonModifier3D.BONE_AXIS_PLUS_Z
			modifier.primary_rotation_axis = Vector3.AXIS_Y
			modifier.use_secondary_rotation = true
			modifier.use_angle_limitation = true
			modifier.symmetry_limitation = true
			# Granica w Godocie to cały zakres (w obie strony razem).
			modifier.primary_limit_angle = deg_to_rad(2.0 * look.get("yaw", 70.0))
			modifier.secondary_limit_angle = deg_to_rad(2.0 * look.get("pitch", 35.0))
			modifier.primary_damp_threshold = 0.8
			modifier.secondary_damp_threshold = 0.8
			modifier.duration = look.get("duration", 0.3)
			modifier.transition_type = Tween.TRANS_SINE
			modifier.ease_type = Tween.EASE_OUT
			modifier.target_node = modifier.get_path_to(_look_target)
			modifier.set_meta(&"share", float(entry[1]))
			modifier.influence = 0.0
			look_modifiers.append(modifier)
	if not springs.is_empty():
		spring_sim = SpringBoneSimulator3D.new()
		spring_sim.name = "Springs"
		_skeleton.add_child(spring_sim)
		spring_sim.setting_count = springs.size()
		for i in springs.size():
			var spec: Dictionary = springs[i]
			spring_sim.set_root_bone_name(i, bone_name(spec["root"]))
			spring_sim.set_end_bone_name(i, bone_name(spec["end"]))
			spring_sim.set_extend_end_bone(i, true)
			spring_sim.set_end_bone_direction(i, SkeletonModifier3D.BONE_DIRECTION_FROM_PARENT)
			spring_sim.set_end_bone_length(i, spec.get("end_length", 0.08))
			spring_sim.set_stiffness(i, spec.get("stiffness", 1.5))
			spring_sim.set_drag(i, spec.get("drag", 0.4))
			spring_sim.set_gravity(i, spec.get("gravity", 0.0))
			spring_sim.set_radius(i, spec.get("radius", 0.02))


## Patrzenie na punkt (świat) albo koniec patrzenia (null): płynne wejście i wyjście.
func set_look_target(point: Variant) -> void:
	if _look_target == null:
		return
	if point == null:
		_look_goal = 0.0
		return
	_look_target.global_position = point
	_look_goal = 1.0


## Na ziemi (true) albo w powietrzu: w powietrzu stopy nie szukają terenu.
func set_grounded(on: bool) -> void:
	if foot_planter:
		foot_planter.grounded = on


## Stopy na terenie włączone albo wyłączone (np. siedzenie, cutscenka).
func set_foot_ik(on: bool) -> void:
	if foot_planter:
		foot_planter.active = on


## Prędkość ciała postaci (świat, m/s), co klatkę fizyki: pochylenie z przyspieszenia i zmęczenie (oddech).
func drive(velocity: Vector3, delta: float) -> void:
	if body_layers:
		body_layers.feed(velocity, delta)


## Pochylenie z przyspieszenia włączone (false: np. dash, siedzenie).
func set_lean_active(on: bool) -> void:
	if body_layers:
		body_layers.lean_active = on


## Lądowanie z prędkością w dół `speed_down` (m/s): przysiad.
func impact(speed_down: float) -> void:
	if body_layers:
		body_layers.impact(speed_down)


## Długość kroku względem animacji (1 = bez zmian) wzdłuż kierunku ruchu `along` (osie modelu, + Z = przód);
## działa ze stopami na terenie.
func set_stride(scale: float, along := Vector3.BACK) -> void:
	if foot_planter:
		foot_planter.stride_scale = scale
		foot_planter.stride_dir = along


## Kierunek ruchu dla stanu z `spaces` (x = w lewo, y = w przód, względem modelu).
func set_direction(state_name: StringName, direction: Vector2) -> void:
	if tree and spaces.has(state_name) and direction.length_squared() > 0.0001:
		tree.set("parameters/%s/blend_position" % state_name, direction.normalized())


## Stopy w miejscu (postać stoi): przy obrocie stopy robią kroki zamiast ślizgać się po ziemi.
func set_lock_feet(on: bool) -> void:
	if foot_planter:
		foot_planter.lock_feet = on


## Nazwa klipu stanu (stan z `spaces`: pierwszy z jego klipów).
func clip_of(state_name: StringName) -> StringName:
	if spaces.has(state_name):
		return (spaces[state_name] as Dictionary).keys()[0]
	return clips.get(state_name, state_name)


## Wszystkie klipy stanu.
func _clips_of(state_name: StringName) -> Array:
	return (spaces[state_name] as Dictionary).keys() if spaces.has(state_name) else [clip_of(state_name)]


## Faza bieżącego stanu (0..1): pozycja w klipie / długość klipu.
func cycle_phase() -> float:
	if tree == null or state == &"":
		return 0.0
	var length: float = tree.get("parameters/%s/current_length" % state)
	if length <= 0.0:
		return 0.0
	return fposmod(float(tree.get("parameters/%s/current_position" % state)) / length, 1.0)


## Poza trzymana pod akcją (`hold` w konfiguracji akcji) włączona albo wyłączona, płynnie.
func set_hold(action: StringName, on: bool) -> void:
	if _holds.has(action):
		_holds[action][1] = 1.0 if on else 0.0


## Celowanie: tułów ustawia dłonie na wprost modelu, z pochyleniem celu `pitch` (radiany, + w górę).
func set_aim(on: bool, pitch := 0.0) -> void:
	if body_layers:
		body_layers.aim = 1.0 if on else 0.0
		body_layers.aim_pitch = pitch


func _process(delta: float) -> void:
	for action: StringName in _holds:
		var hold: Array = _holds[action]
		hold[0] = move_toward(hold[0], hold[1], delta / (0.08 if hold[1] > hold[0] else 0.22))
		tree.set("parameters/%s_hold/blend_amount" % action, smoothstep(0.0, 1.0, hold[0]))
	if look_modifiers.is_empty():
		return
	_look_weight = move_toward(_look_weight, _look_goal, delta / 0.35)
	var eased := smoothstep(0.0, 1.0, _look_weight)
	for modifier in look_modifiers:
		modifier.influence = eased * float(modifier.get_meta(&"share"))


## Ciało postaci (CollisionObject3D nad modelem), którego nie widzą promienie stóp.
func _body() -> CollisionObject3D:
	var node := model.get_parent()
	while node:
		if node is CollisionObject3D:
			return node
		node = node.get_parent()
	return null


## Stan ruchu i szybkość odtwarzania (1 = normalna). Nieznany stan jest pomijany. `phase` (0..1): cykl kroku
## zaczyna się w tej fazie (np. bieg po klipie startu); bez niej faza jak w poprzednim cyklu (`sync`). `fade` (s):
## inne przenikanie niż z `xfade_to`.
func set_state(next: StringName, speed_scale := 1.0, phase := -1.0, fade := -1.0) -> void:
	if tree == null or seated:
		return
	_transition(next, phase, fade)
	tree.set("parameters/speed/scale", speed_scale)


## Odpala akcję (OneShot) z konfiguracji `actions`.
func fire(action: StringName) -> void:
	if tree and actions.has(action):
		tree.set("parameters/%s/request" % action, AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


## Poza siedząca (true) albo powrót do zwykłych animacji (false).
## Z `seat_state`: klip siedzenia, a model podniesiony tak, żeby biodra były tam, gdzie w pozie spoczynkowej
## (miejsce siedzenia w pojazdach jest liczone od bioder stojącej postaci).
func set_seated(on: bool) -> void:
	seated = on
	if tree == null or _skeleton == null:
		return
	set_foot_ik(not on)
	set_lean_active(not on)
	if seat_state != &"":
		var node := model as Node3D
		if on and _seat_lift == 0.0 and node:
			_seat_lift = _hips_rest_height() - _clip_hips_height(seat_state)
			node.position.y += _seat_lift
		elif not on and node:
			node.position.y -= _seat_lift
			_seat_lift = 0.0
		_transition(seat_state if on else states[0])
		return
	tree.active = not on
	_skeleton.reset_bone_poses()
	if not on:
		_transition(states[0])
		return
	for entry: Array in seat_pose:
		_bend(entry[0], entry[1], entry[2], entry[3])


func _hips_rest_height() -> float:
	var hips := bone(&"Hips")
	return _skeleton.get_bone_global_rest(hips).origin.y if hips >= 0 else 0.0


## Wysokość bioder na początku klipu (ścieżka pozycji kości Hips); bez ścieżki: jak w pozie spoczynkowej.
func _clip_hips_height(state_name: StringName) -> float:
	var anim: Animation = null
	if _player and _player.has_animation(clip_of(state_name)):
		anim = _player.get_animation(clip_of(state_name))
	var hips_name := String(bone_name(&"Hips"))
	if anim:
		for t in anim.get_track_count():
			var path := anim.track_get_path(t)
			if anim.track_get_type(t) == Animation.TYPE_POSITION_3D and path.get_concatenated_subnames() == hips_name:
				var parent := _skeleton.get_bone_parent(bone(&"Hips"))
				# Ścieżki pozycji po imporcie z normalize_position_tracks są w jednostkach motion_scale szkieletu.
				var local := anim.position_track_interpolate(t, 0.0) * _skeleton.motion_scale
				var parent_pose := _skeleton.get_bone_global_rest(parent) if parent >= 0 else Transform3D.IDENTITY
				return (parent_pose * local).y
	return _hips_rest_height()


func skeleton() -> Skeleton3D:
	return _skeleton


## Nazwa kości w modelu dla nazwy z profilu.
func bone_name(profile_bone: StringName) -> StringName:
	return bones.get(profile_bone, profile_bone)


## Indeks kości w szkielecie dla nazwy z profilu; -1, gdy model jej nie ma.
func bone(profile_bone: StringName) -> int:
	if _skeleton == null:
		return -1
	return _skeleton.find_bone(bone_name(profile_bone))


## Gniazdo `Socket_<nazwa>` (po imporcie dziecko BoneAttachment3D); null, gdy model go nie ma.
func socket(socket_name: StringName) -> Node3D:
	if model == null:
		return null
	return model.find_child(SOCKET_PREFIX + String(socket_name), true, false) as Node3D


## Ścieżki filtra dla kości z profilu: dokładnie takie, jakie mają ścieżki klipu `clip`. Godot porównuje je napis
## w napis, a ten sam szkielet bywa zapisany różnie (`PlayerRig/Skeleton3D:chest` w klipach modelu,
## `%GeneralSkeleton:Chest` w bibliotekach po retargetingu): ścieżka złożona ręcznie nie trafiłaby w żadną kość.
func _bone_paths(profile_bones: Array, clip: StringName) -> Array[NodePath]:
	var paths: Array[NodePath] = []
	if _player == null or not _player.has_animation(clip):
		return paths
	var wanted := {}
	for profile_bone: StringName in profile_bones:
		wanted[String(bone_name(profile_bone))] = true
	var anim := _player.get_animation(clip)
	for t in anim.get_track_count():
		var path := anim.track_get_path(t)
		if wanted.has(String(path.get_concatenated_subnames())) and not paths.has(path):
			paths.append(path)
	return paths


## Obraca kość wokół jej lokalnej osi X w tę stronę, w którą jej koniec idzie
## bardziej do przodu (+Z szkieletu, model patrzy w +Z) albo bardziej w dół.
## Kierunek dobierany w locie: starsze modele mają osie kości z eksportu, nie z profilu.
func _bend(profile_bone: StringName, profile_child: StringName, degrees: float, goal: String) -> void:
	var index := bone(profile_bone)
	var child := bone(profile_child)
	if index < 0 or child < 0:
		return
	var base := _skeleton.get_bone_pose_rotation(index)
	var best := base
	var best_score := -INF
	for sign: float in [1.0, -1.0]:
		var rotation := base * Quaternion(Vector3.RIGHT, deg_to_rad(degrees * sign))
		_skeleton.set_bone_pose_rotation(index, rotation)
		var head := _skeleton.get_bone_global_pose(index).origin
		var tail := _skeleton.get_bone_global_pose(child).origin
		var score := (tail.z - head.z) if goal == "forward" else (head.y - tail.y)
		if score > best_score:
			best_score = score
			best = rotation
	_skeleton.set_bone_pose_rotation(index, best)


func _transition(next: StringName, phase := -1.0, fade := -1.0) -> void:
	if not states.has(next):
		return
	if next == state and tree.get("parameters/loco/current_state") == String(next):
		return
	if sync.has(next) and _player and _player.has_animation(clip_of(next)):
		if phase < 0.0 and sync.has(state):
			phase = fposmod(cycle_phase() - float(sync[state]) + float(sync[next]), 1.0)
		if phase >= 0.0:
			tree.set("parameters/seek_%s/seek_request" % next, phase * _player.get_animation(clip_of(next)).length)
	_loco.xfade_time = fade if fade >= 0.0 else xfade_to.get(next, xfade)
	state = next
	tree.set("parameters/loco/transition_request", String(next))

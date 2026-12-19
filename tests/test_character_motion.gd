extends Node
## Ruch postaci na kontrakcie (etap 3b planu postaci): manekin farmera (art/models/chars/farmer/mannequin_a.glb)
## na animacjach Quaternius UAL przez CharacterVisual, stopy na terenie (FootPlanter), patrzenie, kości sprężyste.
##   - UAL: każda ścieżka animacji trafia w kość manekina, chód rusza nogami, a biodra i stopy zostają
##     na wysokości manekina (przeliczenie ruchu na jego wzrost),
##   - stopy: na płaskim nic nie zmieniają, na zboczu 20° i na schodku kostki są na swojej wysokości nad terenem,
##     biodra schodzą, bez animacji nic się nie nawarstwia z klatki na klatkę,
##   - patrzenie: głowa obraca się do celu, nie dalej niż granica, i wraca po końcu patrzenia,
##   - sprężyny: plecak odchyla się po szarpnięciu i wraca,
##   - farmer v2 (wariant B): UAL trafia w jego kości, 8 łańcuchów sprężystych ze stawami, 5 gniazd,
##   - warstwy ruchu farmera (PlayerAnimator): prędkości i fazy klipów kroku zgodne z pomiarem, długość kroku,
##     przejście truchtu w sprint w tej samej fazie, stopy w miejscu przy obrocie (kroki), pochylenie
##     z przyspieszenia, zmęczenie po sprincie, przysiad po lądowaniu, celowanie w biegu (dłonie na celu),
##   - gracz: start i stop biegu z klipów, bieg w bok przy celowaniu (8 kierunków).
## Uruchom:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/test_character_motion.tscn

const MANNEQUIN := "res://art/models/chars/farmer/mannequin_a.glb"
const UAL := "res://art/third_party/quaternius_ual1/UAL1_Standard.glb"

var _failures := 0
var _ual: AnimationLibrary


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Engine.max_fps = 60
	var ual_scene := (load(UAL) as PackedScene).instantiate()
	_ual = (ual_scene.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).get_animation_library(&"")
	ual_scene.free()
	_check(_ual != null and _ual.has_animation(&"Walk"), "biblioteka UAL wczytana (%d klipów)" % (_ual.get_animation_list().size() if _ual else 0))

	print("== UAL na manekinie ==")
	await _test_ual()
	print("== Stopy na terenie ==")
	await _test_feet()
	print("== Patrzenie ==")
	await _test_look()
	print("== Kości sprężyste ==")
	await _test_springs()
	print("== Farmer v2 (wariant B) ==")
	await _test_farmer_b()
	print("== Warstwy ruchu farmera v2 ==")
	await _test_farmer_layers()

	print("== Celowanie w biegu w bok ==")
	await _test_aim()
	print("== Gracz: start, bieg, stop, bieg w bok ==")
	await _test_player_moves()

	print("TESTY OK" if _failures == 0 else "TESTY: %d błędów" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


# --- przygotowanie --------------------------------------------------------------------------------

## Manekin w punkcie `at` (początek modelu = ziemia pod środkiem ciała) z CharacterVisual.
func _spawn(at: Vector3, config: Dictionary = {}) -> CharacterVisual:
	var holder := Node3D.new()
	holder.name = "Mannequin"
	add_child(holder)
	holder.global_position = at
	var model := (load(MANNEQUIN) as PackedScene).instantiate() as Node3D
	holder.add_child(model)
	var visual := CharacterVisual.new()
	visual.states = [&"Idle", &"Walk"]
	visual.looped = [&"Idle", &"Walk"]
	visual.libraries = {&"": _ual}
	for key: String in config:
		visual.set(key, config[key])
	holder.add_child(visual)
	_check(visual.setup(model), "manekin: setup (%s)" % ", ".join(config.keys()))
	# Poza po modyfikatorach (stopy, patrzenie, sprężyny) jest widoczna tylko w skeleton_updated:
	# potem Godot przywraca pozę z animacji.
	var skel := visual.skeleton()
	var final := {}
	visual.set_meta(&"final", final)
	skel.skeleton_updated.connect(func() -> void:
		for i in skel.get_bone_count():
			final[i] = skel.get_bone_global_pose(i))
	return visual


func _box(pos: Vector3, size: Vector3, rot := Vector3.ZERO) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	add_child(body)
	body.global_position = pos
	body.rotation = rot
	return body


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Kość w świecie w pozie końcowej (po modyfikatorach, z ostatniego skeleton_updated).
func _bone_world(visual: CharacterVisual, profile_bone: StringName) -> Transform3D:
	var skel := visual.skeleton()
	var final: Dictionary = visual.get_meta(&"final")
	var index := visual.bone(profile_bone)
	return skel.global_transform * (final[index] as Transform3D if final.has(index) else skel.get_bone_global_pose(index))


func _free(visual: CharacterVisual) -> void:
	visual.get_parent().queue_free()


# --- testy ----------------------------------------------------------------------------------------

func _test_ual() -> void:
	var visual := _spawn(Vector3(20, 0, 0))
	var skel := visual.skeleton()
	var missing := {}
	var tracks := 0
	for clip_name in _ual.get_animation_list():
		var anim := _ual.get_animation(clip_name)
		for t in anim.get_track_count():
			var path := anim.track_get_path(t)
			if path.get_subname_count() == 0:
				continue
			tracks += 1
			if skel.find_bone(path.get_concatenated_subnames()) < 0:
				missing[path.get_concatenated_subnames()] = true
	_check(missing.is_empty(), "każda ścieżka UAL trafia w kość manekina (%d ścieżek) %s" % [tracks, missing.keys()])
	_check(skel.name == &"GeneralSkeleton", "szkielet manekina po imporcie: %GeneralSkeleton")

	var rest_hips := (skel.global_transform * skel.get_bone_global_rest(visual.bone(&"Hips"))).origin.y
	var rest_ankle := (skel.global_transform * skel.get_bone_global_rest(visual.bone(&"LeftFoot"))).origin.y
	visual.set_state(&"Walk")
	var swing := 0.0
	var lowest := INF
	var hips_min := INF
	var hips_max := -INF
	for i in 40:
		await get_tree().process_frame
		await get_tree().process_frame
		var thigh := skel.get_bone_pose_rotation(visual.bone(&"LeftUpperLeg"))
		swing = maxf(swing, rad_to_deg(thigh.angle_to(skel.get_bone_rest(visual.bone(&"LeftUpperLeg")).basis.get_rotation_quaternion())))
		lowest = minf(lowest, minf(_bone_world(visual, &"LeftFoot").origin.y, _bone_world(visual, &"RightFoot").origin.y))
		var h := _bone_world(visual, &"Hips").origin.y
		hips_min = minf(hips_min, h)
		hips_max = maxf(hips_max, h)
	_check(swing > 12.0, "Walk z UAL rusza udem manekina (do %.0f°)" % swing)
	_check(absf(lowest - rest_ankle) < 0.06, "w chodzie stopa schodzi do ziemi (kostka najniżej %.3f, w spoczynku %.3f)" % [lowest, rest_ankle])
	_check(hips_min > rest_hips - 0.12 and hips_max < rest_hips + 0.06,
		"biodra na wysokości manekina, nie UAL (%.2f..%.2f, w spoczynku %.2f)" % [hips_min, hips_max, rest_hips])
	_free(visual)


func _test_feet() -> void:
	# Płasko: stopy z IK = stopy bez IK.
	_box(Vector3(0, -0.5, 0), Vector3(6, 1, 6))
	var flat := _spawn(Vector3(0, 0, 0), {"foot_ik": {}})
	_check(flat.foot_planter != null, "foot_ik = {} włącza stopy z ustawieniami domyślnymi")
	await _wait(0.6)
	var with_ik := [_bone_world(flat, &"LeftFoot").origin, _bone_world(flat, &"RightFoot").origin]
	flat.set_foot_ik(false)
	await _wait(0.1)
	var without := [_bone_world(flat, &"LeftFoot").origin, _bone_world(flat, &"RightFoot").origin]
	var diff := maxf(with_ik[0].distance_to(without[0]), with_ik[1].distance_to(without[1]))
	_check(diff < 0.004, "płasko: stopy jak w animacji (różnica %.1f mm)" % (diff * 1000.0))
	_check(absf(flat.foot_planter.hip_drop) < 0.005, "płasko: biodra nie schodzą (%.3f)" % flat.foot_planter.hip_drop)
	_free(flat)

	# Zbocze 20° (wznosi się w stronę +X, czyli w lewo od manekina): lewa stopa wyżej, prawa niżej.
	var angle := deg_to_rad(20.0)
	var slope_center := Vector3(10, 0, 0)
	_box(slope_center + Vector3(0, -0.5 / cos(angle), 0), Vector3(8, 1, 6), Vector3(0, 0, angle))
	await get_tree().physics_frame
	await get_tree().physics_frame
	var on_slope := _spawn(slope_center, {"foot_ik": {}})
	await _wait(1.0)
	var rest_ankle := on_slope.skeleton().get_bone_global_rest(on_slope.bone(&"LeftFoot")).origin.y
	var heights := []
	for side in [&"LeftFoot", &"RightFoot"]:
		var ankle := _bone_world(on_slope, side).origin
		var ground := (ankle.x - slope_center.x) * tan(angle)
		heights.append(ankle.y - ground)
	_check(absf(heights[0] - rest_ankle) < 0.04 and absf(heights[1] - rest_ankle) < 0.04,
		"zbocze 20°: obie kostki %.3f / %.3f nad terenem (w spoczynku %.3f)" % [heights[0], heights[1], rest_ankle])
	_check(on_slope.foot_planter.hip_drop < -0.02, "zbocze 20°: biodra niżej o %.3f m" % -on_slope.foot_planter.hip_drop)
	var knee := _bone_world(on_slope, &"RightLowerLeg").origin
	var hip := _bone_world(on_slope, &"RightUpperLeg").origin
	var foot := _bone_world(on_slope, &"RightFoot").origin
	var forward := (knee - (hip + foot) * 0.5).z
	_check(forward > -0.01, "zbocze 20°: kolano zgina się do przodu, nie do tyłu (%.3f)" % forward)
	_free(on_slope)

	# Schodek 15 cm pod lewą stopą.
	var step_at := Vector3(-10, 0, 0)
	_box(step_at + Vector3(0, -0.5, 0), Vector3(4, 1, 4))
	_box(step_at + Vector3(0.3, 0.075, 0), Vector3(0.6, 0.15, 1.0))  # od osi ciała w lewo: tylko pod lewą stopą
	await get_tree().physics_frame
	await get_tree().physics_frame
	var stepper := _spawn(step_at, {"foot_ik": {}})
	await _wait(1.0)
	var left := _bone_world(stepper, &"LeftFoot").origin.y - step_at.y
	var right := _bone_world(stepper, &"RightFoot").origin.y - step_at.y
	_check(absf((left - right) - 0.15) < 0.03, "schodek 15 cm: lewa stopa wyżej o %.3f m" % (left - right))

	# Bez animacji (drzewo wyłączone) poprawki nie nawarstwiają się z klatki na klatkę.
	stepper.tree.active = false
	await _wait(0.3)
	var before := _bone_world(stepper, &"LeftFoot").origin
	await _wait(0.5)
	var drift := before.distance_to(_bone_world(stepper, &"LeftFoot").origin)
	_check(drift < 0.002, "bez animacji stopa stoi (dryf %.1f mm)" % (drift * 1000.0))
	_free(stepper)


func _test_look() -> void:
	var visual := _spawn(Vector3(0, 0, 30), {"look": {"bones": [[&"Neck", 0.4], [&"Head", 1.0]], "yaw": 70.0, "pitch": 35.0}})
	await _wait(0.3)
	var head := _bone_world(visual, &"Head").origin
	var yaw := func() -> float:
		var z := _bone_world(visual, &"Head").basis.z
		return rad_to_deg(atan2(z.x, z.z))
	visual.set_look_target(head + Vector3(sin(deg_to_rad(45.0)), 0, cos(deg_to_rad(45.0))) * 2.0)
	await _wait(1.2)
	var to_left: float = yaw.call()
	_check(absf(to_left - 45.0) < 10.0, "cel 45° w lewo: głowa obrócona o %.0f°" % to_left)
	visual.set_look_target(head + Vector3(-0.1, 0, -2.0))
	await _wait(1.2)
	var behind: float = absf(yaw.call())
	var neck_z := _bone_world(visual, &"Neck").basis.z
	var head_z := _bone_world(visual, &"Head").basis.z
	var relative := rad_to_deg(absf(atan2(head_z.x, head_z.z) - atan2(neck_z.x, neck_z.z)))
	_check(behind > 40.0 and behind < 130.0, "cel za plecami: głowa się obraca, ale nie odwraca do tyłu (%.0f°)" % behind)
	_check(relative <= 75.0, "cel za plecami: głowa względem szyi w granicy 70° (%.0f°)" % relative)
	visual.set_look_target(null)
	await _wait(1.2)
	var back: float = absf(yaw.call())
	_check(back < 5.0, "koniec patrzenia: głowa wraca na wprost (%.0f°)" % back)
	_free(visual)


func _test_springs() -> void:
	var config := {"springs": [{"root": &"Spring_Backpack_01", "end": &"Spring_Backpack_02", "stiffness": 1.2, "drag": 0.35}]}
	var visual := _spawn(Vector3(0, 0, -30), config)
	_check(visual.spring_sim != null and visual.spring_sim.get_joint_count(0) == 2, "symulator sprężyn z łańcuchem plecaka (2 kości)")
	await _wait(0.5)
	var holder := visual.get_parent() as Node3D
	var skel := visual.skeleton()
	var bone := visual.bone(&"Spring_Backpack_01")  # kość, na której wisi cały plecak
	# Odchylenie od pozy z animacji (ta sama klatka): to, co dokłada sprężyna.
	var lag := func() -> float:
		var final: Dictionary = visual.get_meta(&"final")
		var animated := skel.get_bone_global_pose(bone).basis.get_rotation_quaternion()
		return rad_to_deg((final[bone] as Transform3D).basis.get_rotation_quaternion().angle_to(animated))
	var calm: float = lag.call()
	var peak := 0.0
	for i in 8:
		holder.global_position += Vector3(0, 0, 0.12)
		await get_tree().process_frame
		peak = maxf(peak, lag.call())
	for i in 20:
		await get_tree().process_frame
		peak = maxf(peak, lag.call())
	_check(calm < 2.0, "w spoczynku sprężyna nie odchyla plecaka (%.1f°)" % calm)
	_check(peak > 3.0, "szarpnięcie: plecak zostaje w tyle o %.1f°" % peak)
	await _wait(3.0)
	var settled: float = lag.call()
	_check(settled < 1.5, "po 3 s plecak wraca (%.1f°)" % settled)
	_free(visual)


## Farmer v2 na tej samej mechanice: UAL trafia w jego kości, każdy łańcuch sprężysty ma stawy (też jednokostne:
## chustka, sakwy), gniazda z kontraktu są na miejscu.
func _test_farmer_b() -> void:
	var config := {"path": Player.FARMER_V2, "springs": PlayerAnimator.SPRINGS}
	var holder := Node3D.new()
	add_child(holder)
	holder.global_position = Vector3(30, 0, 30)
	var model := (load(config["path"]) as PackedScene).instantiate() as Node3D
	holder.add_child(model)
	var visual := CharacterVisual.new()
	visual.states = [&"Idle", &"Walk"]
	visual.libraries = {&"": _ual}
	visual.springs = config["springs"]
	visual.foot_ik = {}
	holder.add_child(visual)
	_check(visual.setup(model), "farmer B: setup z UAL, stopami i sprężynami")
	var skel := visual.skeleton()
	var missing := 0
	for clip_name in _ual.get_animation_list():
		var anim := _ual.get_animation(clip_name)
		for t in anim.get_track_count():
			var path := anim.track_get_path(t)
			if path.get_subname_count() > 0 and skel.find_bone(path.get_concatenated_subnames()) < 0:
				missing += 1
	_check(missing == 0, "farmer B: każda ścieżka UAL trafia w kość (%d chybionych)" % missing)
	var empty := []
	for i in visual.spring_sim.setting_count:
		if visual.spring_sim.get_joint_count(i) < 1:
			empty.append(visual.spring_sim.get_root_bone_name(i))
	_check(empty.is_empty() and visual.spring_sim.setting_count == 8,
		"farmer B: 8 łańcuchów sprężystych, każdy ze stawami %s" % [empty])
	var sockets := [&"HandR", &"HandL", &"Head", &"Lamp", &"Back"].filter(func(n: StringName) -> bool: return visual.socket(n) != null)
	_check(sockets.size() == 5, "farmer B: gniazda %s" % [sockets])
	await _wait(0.3)
	holder.queue_free()


## Warstwy ruchu na PlayerAnimator (bez gracza: stany, krok i ruch ciała podawane wprost).
func _test_farmer_layers() -> void:
	# Klipy kroku: prędkość bez ślizgania i faza lewej stopy z przodu jak w stałych PlayerAnimator.
	var own := PlayerAnimator.own_library()
	for state_name: StringName in PlayerAnimator.STRIDE_SPEED:
		var clip := String(PlayerAnimator.CLIPS.get(state_name, PlayerAnimator.SPACES.get(state_name, {}).keys().front() if PlayerAnimator.SPACES.has(state_name) else state_name))
		var library := own if clip.begins_with("own/") else _ual
		var m := ClipMeasure.measure(self, Player.FARMER_V2, library, StringName(clip.trim_prefix("own/")))
		var want: float = PlayerAnimator.STRIDE_SPEED[state_name]
		var phase_gap := absf(fposmod(float(m["phase"]) - float(PlayerAnimator.SYNC[state_name]) + 0.5, 1.0) - 0.5)
		_check(absf(float(m["speed"]) - want) / want < 0.06 and phase_gap < 0.03,
			"%s (%s): %.2f m/s (stała %.2f), faza %.3f (stała %.3f)" % [state_name, clip, m["speed"], want, m["phase"], PlayerAnimator.SYNC[state_name]])
	# Kierunki biegu: ten sam czas i faza (inaczej mieszanie by się rozjeżdżało).
	var lengths := {}
	for clip: StringName in PlayerAnimator.SPACES[&"Run"]:
		lengths[snappedf(own.get_animation(String(clip).trim_prefix("own/")).length, 0.001)] = true
	_check(lengths.size() == 1 and PlayerAnimator.SPACES[&"Run"].size() == 8, "bieg: 8 kierunków, jedna długość cyklu %s" % [lengths.keys()])

	_box(Vector3(0, -0.5, 60), Vector3(8, 1, 8))
	await get_tree().physics_frame
	await get_tree().physics_frame
	var visual := _spawn_farmer(Vector3(0, 0, 60))
	var animator := visual as PlayerAnimator
	var holder := visual.get_parent() as Node3D
	await _wait(0.5)

	# Długość kroku: w truchcie stopy sięgają do przodu i do tyłu na 60% (wolny trucht w wodzie).
	var reach := func(scale: float) -> float:
		animator.set_stride(scale)
		var most := 0.0
		for i in 40:
			await get_tree().process_frame
			var hips := _bone_world(visual, &"Hips").origin
			for side in [&"LeftFoot", &"RightFoot"]:
				most = maxf(most, absf((holder.global_transform.affine_inverse() * _bone_world(visual, side).origin).z
					- (holder.global_transform.affine_inverse() * hips).z))
		return most
	animator.set_state(&"Run")
	await _wait(0.4)
	var full: float = await reach.call(1.0)
	var short: float = await reach.call(0.6)
	_check(absf(short / full - 0.6) < 0.08, "długość kroku 0,6: stopy sięgają %.2f m zamiast %.2f m (x%.2f)" % [short, full, short / full])
	animator.set_stride(1.0)

	# Przejście truchtu w sprint: sprint zaczyna się w tej samej fazie kroku.
	await _wait(0.37)
	var run_phase := animator.cycle_phase()
	animator.set_state(&"Sprint")
	await get_tree().process_frame  # sygnał przed _process: drzewo animacji liczy klatkę dopiero po nim
	await get_tree().process_frame
	run_phase = fposmod(run_phase + get_process_delta_time() / PlayerAnimator.own_library().get_animation(&"Run").length, 1.0)
	var expected := fposmod(run_phase - float(PlayerAnimator.SYNC[&"Run"]) + float(PlayerAnimator.SYNC[&"Sprint"]), 1.0)
	var gap := absf(fposmod(animator.cycle_phase() - expected + 0.5, 1.0) - 0.5)
	_check(gap < 0.08, "trucht -> sprint w tej samej fazie kroku (trucht %.2f, sprint %.2f, oczekiwana %.2f)" % [run_phase, animator.cycle_phase(), expected])

	# Stopy w miejscu: przy obrocie postaci o 70° stopy najpierw stoją, potem robią kroki.
	animator.set_state(&"Idle")
	animator.set_lock_feet(true)
	await _wait(1.0)
	var planter := animator.foot_planter
	var start := [_bone_world(visual, &"LeftFoot").origin, _bone_world(visual, &"RightFoot").origin]
	var steps := planter.steps_taken
	for i in 6:  # 12° w 0,1 s: poniżej progu kroku
		holder.rotate_y(deg_to_rad(2.0))
		await get_tree().process_frame
	var drift := maxf(start[0].distance_to(_bone_world(visual, &"LeftFoot").origin), start[1].distance_to(_bone_world(visual, &"RightFoot").origin))
	_check(planter.lock_weight() > 0.99 and drift < 0.02 and planter.steps_taken == steps,
		"obrót o 12°: stopy stoją w miejscu (przesunięcie %.1f cm)" % (drift * 100.0))
	for i in 29:
		holder.rotate_y(deg_to_rad(2.0))
		await get_tree().process_frame
	await _wait(0.8)
	var facing := holder.global_basis.z
	var feet_dir := (_bone_world(visual, &"LeftToes").origin - _bone_world(visual, &"LeftFoot").origin)
	var foot_turn := rad_to_deg(Vector2(feet_dir.x, feet_dir.z).angle_to(Vector2(facing.x, facing.z)))
	_check(planter.steps_taken - steps >= 2 and absf(foot_turn) < 12.0,
		"obrót o 70°: %d kroków, stopa dostawiona za ciałem (%.0f° od przodu)" % [planter.steps_taken - steps, foot_turn])
	animator.set_lock_feet(false)

	# Pochylenie: start do przodu, hamowanie do tyłu (osie modelu: y = przód).
	var layers := animator.body_layers
	var forward := holder.global_basis.z
	var peak_forward := 0.0
	var peak_tilt := 0.0
	for i in 20:
		animator.drive(forward * minf(i * 0.6, 5.0), 1.0 / 60.0)
		await get_tree().process_frame
		peak_forward = maxf(peak_forward, layers.lean.y)
		peak_tilt = maxf(peak_tilt, rad_to_deg(planter.body_tilt.get_angle()))
	await _wait(0.4)
	var peak_back := 0.0
	for i in 12:
		animator.drive(forward * maxf(5.0 - i * 0.6, 0.0), 1.0 / 60.0)
		await get_tree().process_frame
		peak_back = minf(peak_back, layers.lean.y)
	_check(peak_forward > 0.08 and peak_back < -0.06, "pochylenie: start do przodu (%.2f), hamowanie do tyłu (%.2f)" % [peak_forward, peak_back])
	_check(peak_tilt > 1.0, "pochylenie całego ciała idzie przez stopy (do %.1f°)" % peak_tilt)

	# Zmęczenie: 4 s sprintu podnosi oddech.
	var calm := layers.exertion
	for i in 240:
		animator.drive(forward * 8.5, 1.0 / 60.0)
	_check(layers.exertion > calm + 0.25, "po 4 s sprintu zmęczenie %.2f (było %.2f)" % [layers.exertion, calm])

	# Przysiad po lądowaniu: biodra w dół i z powrotem.
	animator.drive(Vector3.ZERO, 1.0 / 60.0)
	animator.impact(6.0)
	var deepest := 0.0
	for i in 15:
		await get_tree().process_frame
		deepest = maxf(deepest, planter.extra_drop)
	await _wait(1.0)
	_check(deepest > 0.04 and planter.extra_drop < 0.005, "lądowanie 6 m/s: przysiad %.0f cm, po 1 s %.1f cm" % [deepest * 100.0, planter.extra_drop * 100.0])
	_free(visual)


## Klip strzału na górze ciała liczy się względem miednicy, a ta w biegu w bok jest skręcona o ok. 50°: bez poprawki
## tułowia dłonie celują obok, z poprawką na wprost.
func _test_aim() -> void:
	var visual := _spawn_farmer(Vector3(0, 0, 90))
	var animator := visual as PlayerAnimator
	var holder := visual.get_parent() as Node3D
	animator.set_foot_ik(false)
	var off_target := func() -> float:
		var worst := 0.0
		for i in 45:
			await get_tree().process_frame
			var mid := (_bone_world(visual, &"LeftHand").origin + _bone_world(visual, &"RightHand").origin) * 0.5
			var arms := holder.global_basis.inverse() * (mid - _bone_world(visual, &"UpperChest").origin)
			worst = maxf(worst, absf(rad_to_deg(atan2(arms.x, arms.z))))
		return worst
	animator.set_state(&"Run")
	animator.set_direction(&"Run", Vector2(1, 0))  # w lewo
	animator.set_hold(&"shoot", true)
	await _wait(0.6)
	var loose: float = await off_target.call()
	animator.set_aim(true)
	await _wait(0.4)
	var aimed: float = await off_target.call()
	_check(loose > 12.0 and aimed < 4.0, "bieg w bok z pistoletem: dłonie najwyżej %.0f° od celu (bez poprawki tułowia %.0f°)" % [aimed, loose])
	_free(visual)


## PlayerAnimator na prawdziwym graczu (player.tscn), z ruchem jak w player.gd (dochodzenie do prędkości 12 /s),
## ale z prędkością i kierunkiem podawanymi w teście (bez okna klawisze nie ruszają gracza).
func _test_player_moves() -> void:
	_box(Vector3(0, -0.5, -60), Vector3(20, 1, 20))
	var player := (load("res://scenes/player/player.tscn") as PackedScene).instantiate() as Player
	add_child(player)
	player.global_position = Vector3(0, 0.02, -60)
	player.process_mode = Node.PROCESS_MODE_DISABLED  # ruch liczy test
	var animator := player.get_node("Animator") as PlayerAnimator
	animator.process_mode = Node.PROCESS_MODE_ALWAYS
	var visual := player.get_node("Visual") as Node3D
	visual.process_mode = Node.PROCESS_MODE_ALWAYS  # model i jego drzewo animacji
	var forward := -visual.global_basis.z  # gracz patrzy w -Z modelu Visual, model w +Z
	var states := []
	var step := func(goal: Vector3, frames: int) -> void:
		player.move_direction = goal.normalized() if goal.length() > 0.01 else Vector3.ZERO
		for i in frames:
			player.velocity = player.velocity.lerp(goal, clampf(12.0 / 60.0, 0.0, 1.0))
			animator.tick(1.0 / 60.0, true)
			animator.update(player)
			if states.is_empty() or states.back() != animator.state:
				states.append(animator.state)
			await get_tree().physics_frame
	await step.call(Vector3.ZERO, 40)
	states.clear()
	await step.call(forward * player.walk_speed, 18)
	_check(states.front() == &"Start", "ruszenie z miejsca: klip startu (stany %s)" % [states])
	await step.call(forward * player.walk_speed, 12)
	var phase := animator.cycle_phase()
	_check(animator.state == &"Run" and absf(phase - PlayerAnimator.START_EXIT) < 0.15,
		"po starcie bieg w fazie, w której start się kończy (%.2f, stała %.2f)" % [phase, PlayerAnimator.START_EXIT])
	await step.call(forward * player.walk_speed, 30)
	states.clear()
	await step.call(Vector3.ZERO, 50)
	_check(states.size() >= 2 and String(states[0]).begins_with("Stop") and states.back() == &"Idle",
		"zatrzymanie: klip stopu, potem Idle (stany %s)" % [states])
	# Bieg w bok przy celowaniu: farmer patrzy w przód, nogi biegną w lewo.
	player.play_shoot()
	states.clear()
	var left := forward.rotated(Vector3.UP, PI * 0.5)
	await step.call(left * player.walk_speed, 40)
	var blend: Vector2 = animator.tree.get("parameters/Run/blend_position")
	_check(not states.has(&"Start") and animator.state == &"Run" and blend.x > 0.9,
		"celowanie i ruch w lewo: bez startu, bieg w lewo (kierunek %s, stany %s)" % [blend, states])
	player.queue_free()


## Farmer v2 z PlayerAnimator (jak w grze, bez gracza) w punkcie `at`.
func _spawn_farmer(at: Vector3) -> CharacterVisual:
	var holder := Node3D.new()
	holder.name = "Farmer"
	add_child(holder)
	holder.global_position = at
	var model := (load(Player.FARMER_V2) as PackedScene).instantiate() as Node3D
	holder.add_child(model)
	var visual := PlayerAnimator.new()
	holder.add_child(visual)
	_check(visual.setup(model), "farmer v2: PlayerAnimator.setup")
	var skel := visual.skeleton()
	var final := {}
	visual.set_meta(&"final", final)
	skel.skeleton_updated.connect(func() -> void:
		for i in skel.get_bone_count():
			final[i] = skel.get_bone_global_pose(i))
	return visual


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok   ", label)
	else:
		_failures += 1
		printerr("  FAIL ", label)

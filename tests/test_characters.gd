extends Node
## Kontrakt postaci (docs/Postacie_kontrakt.md) i wspólny komponent CharacterVisual.
##   1. Walidator modeli: każdy .glb w art/models/chars/ (wykrywany sam) i starsze modele z listy LEGACY.
##      Sprawdza nazwy kości (profil humanoida), wymagane kości, pozę T, kierunek przodu, osie kości (kierunek
##      i obrót jak w profilu), stopy na ziemi, węzeł korzenia, gniazda, ustawienia importu, położenie pliku
##      i budżety. Liczby z tools/blender/chars/contract.json (to samo czyta sprawdzenie w Blenderze). Odstępstwa starszych modeli
##      są wpisane jako wyjątki; wyjątek, który przestał być potrzebny, też jest błędem (do usunięcia z listy).
##   2. Walidator sam: poprawny model testowy przechodzi bez uwag, zepsuty na każdy sposób jest łapany.
##   3. CharacterVisual na modelu z nazwami z profilu (bez mapy), farmer v1 przez PlayerAnimatorV1
##      (to samo drzewo animacji co przed etapem 3: nazwy węzłów, czasy, filtr kości strzału) i farmer v2
##      przez PlayerAnimator (stany na klipach UAL, synchronizacja kroku, akcje, modyfikatory, siedzenie z klipu).
## Uruchom:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/test_characters.tscn

## Liczby kontraktu: jedno źródło dla Blendera i Godota.
const CONTRACT_PATH := "res://tools/blender/chars/contract.json"
## Starsze modele: klasa budżetu, mapa nazw na profil, wyjątki (kody problemów) do czasu wymiany.
## Ta sama lista jest w docs/Postacie_kontrakt.md (Wyjątki).
var LEGACY := {
	"res://art/models/player.glb": {"class": "farmer", "map": PlayerAnimatorV1.BONES,
		"exempt": ["names", "rest_pose", "bone_roll", "materials", "location"]},
}
## Ścieżki filtra strzału farmera v1 sprzed etapu 3 (PlayerAnimator.UPPER_BODY w starym kodzie).
const FARMER_SHOOT_PATHS := ["PlayerRig/Skeleton3D:chest", "PlayerRig/Skeleton3D:clavicle.L",
	"PlayerRig/Skeleton3D:clavicle.R", "PlayerRig/Skeleton3D:upper_arm.L", "PlayerRig/Skeleton3D:upper_arm.R",
	"PlayerRig/Skeleton3D:forearm.L", "PlayerRig/Skeleton3D:forearm.R", "PlayerRig/Skeleton3D:hand.L",
	"PlayerRig/Skeleton3D:hand.R"]

var _failures := 0
var _profile := SkeletonProfileHumanoid.new()
## Globalne osie kości w pozie referencyjnej profilu (indeks kości profilu -> Basis).
var _profile_basis := {}
var C: Dictionary
var CHARS_DIR: String


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	C = JSON.parse_string(FileAccess.get_file_as_string(ProjectSettings.globalize_path(CONTRACT_PATH)))
	_check(C != null and C.has("budgets"), "kontrakt wczytany (%s, wersja %s)" % [CONTRACT_PATH, C.get("version") if C else "?"])
	CHARS_DIR = C["chars_dir"]
	var globals := {}
	for i in _profile.bone_size:
		var parent := _profile.find_bone(_profile.get_bone_parent(i))
		globals[i] = (globals[parent] as Transform3D if parent >= 0 else Transform3D.IDENTITY) * _profile.get_reference_pose(i)
		_profile_basis[i] = (globals[i] as Transform3D).basis.orthonormalized()
	print("== Walidator: modele w %s ==" % CHARS_DIR)
	var found := _glbs(CHARS_DIR)
	_check(true, "nowe modele: %d" % found.size())
	for path in found:
		var klass := path.trim_prefix(CHARS_DIR + "/").get_slice("/", 0)
		_validate_file(path, klass, {}, [])
	print("== Walidator: starsze modele (wyjątki) ==")
	for path: String in LEGACY:
		var info: Dictionary = LEGACY[path]
		_validate_file(path, info["class"], info["map"], info["exempt"])

	print("== Walidator sam ==")
	_test_validator()

	print("== CharacterVisual: model z nazwami z profilu ==")
	_test_generic_visual()

	print("== PlayerAnimatorV1: farmer v1 ==")
	_test_farmer()

	print("== PlayerAnimator: farmer v2 ==")
	await _test_farmer_v2()

	print("TESTY OK" if _failures == 0 else "TESTY: %d błędów" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


# --- walidator ---------------------------------------------------------------------------------

func _validate_file(path: String, klass: String, bone_map: Dictionary, exempt: Array) -> void:
	var scene := load(path) as PackedScene
	_check(scene != null, "%s: wczytany" % path)
	if scene == null:
		return
	var root := scene.instantiate() as Node3D
	add_child(root)
	var problems := _problems(root, path, klass, bone_map)
	root.queue_free()
	var unexpected := {}
	for code: String in problems:
		if not exempt.has(code):
			unexpected[code] = problems[code]
	var stale := exempt.filter(func(code: String) -> bool: return not problems.has(code))
	_check(unexpected.is_empty(), "%s: zgodny z kontraktem (wyjątki: %s) %s" % [path, exempt, unexpected])
	_check(stale.is_empty(), "%s: każdy wyjątek nadal potrzebny %s" % [path, stale])


## Problemy modelu: kod -> opis. Kody: no_skeleton, map, names, required, rest_pose, facing, bone_axes,
## bone_roll, ground, below_ground, root_transform, sockets, import, vertex_color, location, tris, materials, bones.
func _problems(root: Node3D, path: String, klass: String, bone_map: Dictionary) -> Dictionary:
	var out := {}
	var skeletons := root.find_children("*", "Skeleton3D", true, false)
	if skeletons.size() != 1:
		out["no_skeleton"] = "szkieletów: %d" % skeletons.size()
		return out
	var skel := skeletons[0] as Skeleton3D
	var resolve := func(profile_bone: StringName) -> int:
		return skel.find_bone(bone_map.get(profile_bone, profile_bone))

	# Nazwy: mapa tylko dla starszych modeli; jej klucze muszą być z profilu, wartości w szkielecie.
	if not bone_map.is_empty():
		var bad_map := []
		for key: StringName in bone_map:
			if _profile.find_bone(key) < 0 or skel.find_bone(bone_map[key]) < 0:
				bad_map.append(key)
		if not bad_map.is_empty():
			out["map"] = bad_map
		out["names"] = "własne nazwy kości przez mapę (%d)" % bone_map.size()
	else:
		var foreign := []
		for i in skel.get_bone_count():
			var bone_name := skel.get_bone_name(i)
			if _profile.find_bone(bone_name) < 0 and not (C["extra_prefixes"] as Array).any(func(p: String) -> bool: return bone_name.begins_with(p)):
				foreign.append(bone_name)
		if not foreign.is_empty():
			out["names"] = foreign

	var humanoid: bool = resolve.call(&"Hips") >= 0
	if humanoid:
		var missing := (C["required_biped"] as Array).filter(func(b: String) -> bool: return resolve.call(StringName(b)) < 0)
		if not missing.is_empty():
			out["required"] = missing
		var origin := func(profile_bone: StringName) -> Vector3:
			return skel.global_transform * skel.get_bone_global_rest(resolve.call(profile_bone)).origin
		if missing.is_empty():
			# Poza T: ramię od barku do łokcia poziomo na zewnątrz (lewa +X, prawa -X).
			var left_arm: Vector3 = (origin.call(&"LeftLowerArm") - origin.call(&"LeftUpperArm")).normalized()
			var right_arm: Vector3 = (origin.call(&"RightLowerArm") - origin.call(&"RightUpperArm")).normalized()
			if left_arm.dot(Vector3.RIGHT) < 0.9 or right_arm.dot(Vector3.LEFT) < 0.9:
				out["rest_pose"] = "ramiona %s / %s, a poza T to (1,0,0) / (-1,0,0)" % [left_arm, right_arm]
			# Przód +Z, lewa strona +X: lewe udo po +X, stopa w stronę +Z.
			var foot_dir := (skel.global_basis * skel.get_bone_global_rest(resolve.call(&"LeftFoot")).basis.y).normalized()
			var left_x: float = origin.call(&"LeftUpperLeg").x
			if left_x <= 0.0 or foot_dir.z <= 0.0:
				out["facing"] = "lewe udo x = %.2f, stopa %s" % [left_x, foot_dir]

	# Osie jak w profilu: +Y od stawu do kości-końca (gdy profil ją wskazuje, a model ją ma).
	var bent := []
	for i in _profile.bone_size:
		if _profile.get_tail_direction(i) != SkeletonProfile.TAIL_DIRECTION_SPECIFIC_CHILD:
			continue
		var a: int = resolve.call(_profile.get_bone_name(i))
		var b: int = resolve.call(_profile.get_bone_tail(i))
		if a < 0 or b < 0 or skel.get_bone_parent(b) != a:
			continue
		var local := skel.get_bone_rest(b).origin
		if local.length() > 0.001 and local.normalized().dot(Vector3.UP) < 0.98:
			bent.append(_profile.get_bone_name(i))
	if not bent.is_empty():
		out["bone_axes"] = bent
	# Obrót kości jak w pozie referencyjnej profilu: osie X (zgięcie) i Y (kierunek) w granicy tolerancji.
	var rolled := []
	var tolerance := deg_to_rad(C["axis_tolerance_deg"])
	for i in _profile.bone_size:
		var index: int = resolve.call(_profile.get_bone_name(i))
		if index < 0:
			continue
		var basis := (skel.global_basis * skel.get_bone_global_rest(index).basis).orthonormalized()
		var ref: Basis = _profile_basis[i]
		if basis.x.angle_to(ref.x) > tolerance or basis.y.angle_to(ref.y) > tolerance:
			rolled.append(_profile.get_bone_name(i))
	if not rolled.is_empty():
		out["bone_roll"] = rolled.slice(0, 6) + (["... (%d)" % rolled.size()] if rolled.size() > 6 else [])

	# Stopy na ziemi (dwunożne), nic pod ziemią (wszystkie), w pozie spoczynkowej.
	var box := _mesh_box(root)
	if box.size == Vector3.ZERO:
		out["ground"] = "brak siatki"
	else:
		if box.position.y < -float(C["ground_tolerance"]):
			out["below_ground"] = "dół siatki y = %.3f" % box.position.y
		if humanoid and absf(box.position.y) > float(C["ground_tolerance"]):
			out["ground"] = "dół siatki y = %.3f" % box.position.y

	# Węzeł korzenia i jego dzieci bez obrotu i skali.
	var tilted := []
	for node: Node in [root] + root.get_children():
		if node is Node3D and not (node as Node3D).basis.is_equal_approx(Basis.IDENTITY):
			tilted.append(String(node.name))
	if not tilted.is_empty():
		out["root_transform"] = tilted

	# Gniazda: nazwy z listy, przypięte do kości.
	var bad_sockets := []
	for node in root.find_children(C["socket_prefix"] + "*", "Node3D", true, false):
		var socket_name := String(node.name).trim_prefix(C["socket_prefix"])
		if not (C["sockets"] as Array).has(socket_name) or not node.get_parent() is BoneAttachment3D:
			bad_sockets.append(String(node.name))
	if not bad_sockets.is_empty():
		out["sockets"] = bad_sockets

	# Import: szkielet przemianowany na wspólną nazwę z unikalną nazwą w scenie (tests/_setup_char_imports.tscn).
	if bone_map.is_empty() and (skel.name != C["skeleton_after_import"] or not skel.unique_name_in_owner):
		out["import"] = "szkielet %s, a po imporcie postaci: %%%s" % [skel.name, C["skeleton_after_import"]]
	# Kolor w wierzchołkach mnoży kolor każdego materiału postaci (tests/char_post_import.gd).
	if bone_map.is_empty():
		var plain := []
		for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			for s in mi.mesh.get_surface_count():
				var m := mi.mesh.surface_get_material(s) as BaseMaterial3D
				if m and not m.vertex_color_use_as_albedo:
					plain.append(m.resource_name)
		if not plain.is_empty():
			out["vertex_color"] = plain
	if not path.begins_with("%s/%s/" % [CHARS_DIR, klass]):
		out["location"] = "poza %s/<klasa>/" % CHARS_DIR
	var budgets: Dictionary = C["budgets"]
	if not budgets.has(klass):
		out["location"] = "nieznana klasa budżetu '%s'" % klass
		return out
	var budget: Dictionary = budgets[klass]
	var stats := _mesh_stats(root)
	if stats["tris"] > budget["tris"]:
		out["tris"] = "%d > %d" % [stats["tris"], budget["tris"]]
	if stats["materials"] > budget["materials"]:
		out["materials"] = "%d > %d" % [stats["materials"], budget["materials"]]
	if skel.get_bone_count() > budget["bones"]:
		out["bones"] = "%d > %d" % [skel.get_bone_count(), budget["bones"]]
	return out


func _mesh_box(root: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var b := mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


## Trójkąty i materiały (powierzchnie siatek: każda to osobne wywołanie rysowania).
func _mesh_stats(root: Node3D) -> Dictionary:
	var tris := 0
	var surfaces := 0
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var arrays := mi.mesh.surface_get_arrays(s)
			var indices = arrays[Mesh.ARRAY_INDEX]
			tris += (indices.size() if indices != null else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
			surfaces += 1
	return {"tris": tris, "materials": surfaces}


func _glbs(dir: String) -> Array[String]:
	var out: Array[String] = []
	if not DirAccess.dir_exists_absolute(dir):
		return out
	for sub in DirAccess.get_directories_at(dir):
		out.append_array(_glbs(dir.path_join(sub)))
	for file in DirAccess.get_files_at(dir):
		if file.get_extension() == "glb":
			out.append(dir.path_join(file))
	return out


# --- model testowy z nazwami z profilu ------------------------------------------------------------

## Dwunożny model w pozie T (przodem do +Z, lewa strona +X), osie kości z profilu, stopy na ziemi, gniazdo
## w prawej dłoni, kość sprężysta plecaka, szkielet %GeneralSkeleton jak po imporcie, klipy Idle / Walk / Attack
## ze ścieżkami jak w bibliotekach (%GeneralSkeleton:<kość>). Poprawny według kontraktu.
func _dummy() -> Node3D:
	var root := Node3D.new()
	root.name = "Dummy"
	var skel := Skeleton3D.new()
	skel.name = "GeneralSkeleton"
	root.add_child(skel)
	skel.owner = root
	skel.unique_name_in_owner = true
	var chain := [
		[&"Hips", &"", Vector3(0, 1.0, 0), Vector3(0, 1.1, 0)],
		[&"Spine", &"Hips", Vector3(0, 1.1, 0), Vector3(0, 1.25, 0)],
		[&"Chest", &"Spine", Vector3(0, 1.25, 0), Vector3(0, 1.45, 0)],
		[&"Neck", &"Chest", Vector3(0, 1.45, 0), Vector3(0, 1.55, 0)],
		[&"Head", &"Neck", Vector3(0, 1.55, 0), Vector3(0, 1.75, 0)],
		[&"Spring_Backpack_01", &"Chest", Vector3(0, 1.4, -0.15), Vector3(0, 1.2, -0.18)],
	]
	for side in [["Left", 1.0], ["Right", -1.0]]:
		var s: String = side[0]
		var x: float = side[1]
		chain.append_array([
			[StringName(s + "Shoulder"), &"Chest", Vector3(0.05 * x, 1.42, 0), Vector3(0.18 * x, 1.42, 0)],
			[StringName(s + "UpperArm"), StringName(s + "Shoulder"), Vector3(0.18 * x, 1.42, 0), Vector3(0.45 * x, 1.42, 0)],
			[StringName(s + "LowerArm"), StringName(s + "UpperArm"), Vector3(0.45 * x, 1.42, 0), Vector3(0.7 * x, 1.42, 0)],
			[StringName(s + "Hand"), StringName(s + "LowerArm"), Vector3(0.7 * x, 1.42, 0), Vector3(0.8 * x, 1.42, 0)],
			[StringName(s + "UpperLeg"), &"Hips", Vector3(0.1 * x, 1.0, 0), Vector3(0.1 * x, 0.55, 0)],
			[StringName(s + "LowerLeg"), StringName(s + "UpperLeg"), Vector3(0.1 * x, 0.55, 0), Vector3(0.1 * x, 0.1, 0)],
			[StringName(s + "Foot"), StringName(s + "LowerLeg"), Vector3(0.1 * x, 0.1, 0), Vector3(0.1 * x, 0.02, 0.12)],
		])
	var globals := {}
	for entry: Array in chain:
		var basis: Basis
		var in_profile := _profile.find_bone(entry[0])
		if in_profile >= 0:
			basis = _profile_basis[in_profile]
		else:
			var y: Vector3 = (entry[3] - entry[2]).normalized()
			var x_axis := Vector3.FORWARD.cross(y).normalized()
			basis = Basis(x_axis, y, x_axis.cross(y))
		var global := Transform3D(basis, entry[2])
		var index := skel.add_bone(entry[0])
		var parent := -1 if entry[1] == &"" else skel.find_bone(entry[1])
		skel.set_bone_parent(index, parent)
		skel.set_bone_rest(index, global if parent < 0 else (globals[parent] as Transform3D).affine_inverse() * global)
		globals[index] = global
	skel.reset_bone_poses()

	var attach := BoneAttachment3D.new()
	attach.name = "HandR_Attach"
	skel.add_child(attach)
	attach.bone_name = "RightHand"
	var socket := Node3D.new()
	socket.name = "Socket_HandR"
	attach.add_child(socket)

	var body := MeshInstance3D.new()
	body.name = "Body"
	var box := BoxMesh.new()
	box.size = Vector3(0.6, 1.8, 0.3)
	body.mesh = box
	body.position = Vector3(0, 0.9, 0)
	skel.add_child(body)

	var player := AnimationPlayer.new()
	player.name = "AnimationPlayer"
	root.add_child(player)
	var library := AnimationLibrary.new()
	for clip_name in [&"Idle", &"Walk", &"Attack"]:
		var anim := Animation.new()
		anim.length = 1.0
		for bone_path in ["%GeneralSkeleton:Chest", "%GeneralSkeleton:RightUpperArm", "%GeneralSkeleton:LeftUpperLeg"]:
			var track := anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(track, bone_path)
			anim.rotation_track_insert_key(track, 0.0, Quaternion.IDENTITY)
			anim.rotation_track_insert_key(track, 1.0, Quaternion(Vector3.UP, 0.3))
		library.add_animation(clip_name, anim)
	player.add_animation_library(&"", library)
	return root


func _test_validator() -> void:
	var path := CHARS_DIR.path_join("npc/dummy_a.glb")
	var good := _dummy()
	add_child(good)
	var problems := _problems(good, path, "npc", {})
	_check(problems.is_empty(), "poprawny model testowy bez uwag %s" % problems)
	_check(_problems(good, CHARS_DIR.get_base_dir().path_join("dummy.glb"), "npc", {}).has("location"), "łapie: plik poza art/models/chars/<klasa>/")
	_check(_problems(good, CHARS_DIR.path_join("creature/dummy_a.glb"), "creature", {}).is_empty(),
		"model testowy mieści się też w budżecie zwykłego stwora")
	good.queue_free()

	var cases := {
		"names": func(m: Node3D) -> void: _skel(m).set_bone_name(_skel(m).find_bone("Chest"), "chest"),
		"required": func(m: Node3D) -> void: _skel(m).set_bone_name(_skel(m).find_bone("LeftHand"), "Spring_Hand"),
		"ground": func(m: Node3D) -> void: (m.find_child("Body", true, false) as Node3D).position.y += 0.2,
		"below_ground": func(m: Node3D) -> void: (m.find_child("Body", true, false) as Node3D).position.y -= 0.2,
		"rest_pose": func(m: Node3D) -> void: _droop_arms(_skel(m)),
		"facing": func(m: Node3D) -> void: _swap_sides(_skel(m)),
		"bone_axes": func(m: Node3D) -> void: _tilt_axes(_skel(m), "Neck", Vector3.RIGHT, 0.6),
		"bone_roll": func(m: Node3D) -> void: _tilt_axes(_skel(m), "LeftLowerArm", Vector3.UP, 0.7),
		"import": func(m: Node3D) -> void: _skel(m).name = "Skeleton3D",
		"vertex_color": func(m: Node3D) -> void: _plain_material(m),
		"root_transform": func(m: Node3D) -> void: _skel(m).rotation.y = 0.5,
		"sockets": func(m: Node3D) -> void: m.find_child("Socket_HandR", true, false).name = "Socket_Hand",
		"bones": func(m: Node3D) -> void: _add_springs(_skel(m), 60),
		"tris": func(m: Node3D) -> void: _add_mesh(m, 1, 120),
		"materials": func(m: Node3D) -> void: _add_mesh(m, 5, 1),
	}
	for code: String in cases:
		var model := _dummy()
		add_child(model)
		(cases[code] as Callable).call(model)
		var found := _problems(model, path, "npc", {})
		_check(found.has(code), "łapie: %s %s" % [code, found.get(code, found)])
		model.queue_free()


## Materiał bez koloru z wierzchołków (jak tkanina farmera v2 przed skryptem po imporcie).
func _plain_material(model: Node3D) -> void:
	var body := model.find_child("Body", true, false) as MeshInstance3D
	var m := StandardMaterial3D.new()
	m.resource_name = "Plain"
	body.material_override = null
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, (body.mesh as BoxMesh).get_mesh_arrays())
	mesh.surface_set_material(0, m)
	body.mesh = mesh


func _skel(model: Node3D) -> Skeleton3D:
	return model.get_node("GeneralSkeleton") as Skeleton3D


## Ramiona w dół (poza A): obrót rest barków o 45° w dół.
func _droop_arms(skel: Skeleton3D) -> void:
	for side in [["Left", -1.0], ["Right", 1.0]]:
		var i := skel.find_bone(side[0] + "Shoulder")
		var rest := skel.get_bone_rest(i)
		skel.set_bone_rest(i, Transform3D(Basis(Vector3.FORWARD, deg_to_rad(45.0) * side[1]) * rest.basis, rest.origin))


## Model odwrócony tyłem: lustro po X dla nóg (lewe udo po -X).
func _swap_sides(skel: Skeleton3D) -> void:
	for side in ["Left", "Right"]:
		var i := skel.find_bone(side + "UpperLeg")
		var rest := skel.get_bone_rest(i)
		rest.origin.x = -rest.origin.x
		skel.set_bone_rest(i, rest)


## Kość z osiami obróconymi wokół jej osi `axis` (np. zły eksport): kości-dzieci zostają w tym samym miejscu.
func _tilt_axes(skel: Skeleton3D, bone_name: String, axis: Vector3, angle: float) -> void:
	var i := skel.find_bone(bone_name)
	var children := skel.get_bone_children(i)
	var child_globals := []
	for c in children:
		child_globals.append(skel.get_bone_global_rest(c))
	var rest := skel.get_bone_rest(i)
	skel.set_bone_rest(i, Transform3D(rest.basis * Basis(axis, angle), rest.origin))
	var tilted := skel.get_bone_global_rest(i)
	for k in children.size():
		skel.set_bone_rest(children[k], tilted.affine_inverse() * (child_globals[k] as Transform3D))


func _add_springs(skel: Skeleton3D, count: int) -> void:
	var parent := skel.find_bone("Chest")
	for i in count:
		var index := skel.add_bone("Spring_Test_%02d" % i)
		skel.set_bone_parent(index, parent)
		skel.set_bone_rest(index, Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0)))
		parent = index


## Siatka z `surfaces` powierzchniami po `subdiv` podziałów (kula: dużo trójkątów).
func _add_mesh(model: Node3D, surfaces: int, rings: int) -> void:
	var mesh := ArrayMesh.new()
	for s in surfaces:
		var sphere := SphereMesh.new()
		sphere.rings = rings
		sphere.radial_segments = rings * 2
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sphere.get_mesh_arrays())
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = Vector3(0, 1.0, 0)
	_skel(model).add_child(mi)


# --- CharacterVisual ------------------------------------------------------------------------------

func _test_generic_visual() -> void:
	var model := _dummy()
	add_child(model)
	var visual := CharacterVisual.new()
	visual.states = [&"Idle", &"Walk"]
	visual.looped = [&"Idle", &"Walk"]
	visual.actions = {&"attack": {"clip": &"Attack", "bones": CharacterVisual.UPPER_BODY}}
	add_child(visual)
	_check(visual.setup(model), "setup na modelu z nazwami z profilu")
	var shot := (visual.tree.tree_root as AnimationNodeBlendTree).get_node(&"attack") as AnimationNodeOneShot
	# Klip rusza klatką, ramieniem i udem; filtr bierze z nich górną połowę, ścieżkami klipu (z %), bo tak porównuje Godot.
	var expected := [NodePath("%GeneralSkeleton:Chest"), NodePath("%GeneralSkeleton:RightUpperArm")]
	_check(shot.filter_enabled and expected.all(func(p: NodePath) -> bool: return shot.is_path_filtered(p))
		and _filter_count(shot) == expected.size(),
		"filtr akcji: kości górnej połowy z klipu, jego ścieżkami (%d)" % _filter_count(shot))
	_check(visual.bone(&"Chest") == _skel(model).find_bone("Chest") and visual.bone(&"UpperChest") == -1,
		"bone(): nazwa z profilu bez mapy, brakująca kość = -1")
	_check(visual.socket(&"HandR") == model.find_child("Socket_HandR", true, false) and visual.socket(&"Back") == null,
		"socket(): gniazdo po nazwie, brakujące = null")
	visual.set_state(&"Walk", 1.3)
	_check(visual.state == &"Walk" and is_equal_approx(visual.tree.get("parameters/speed/scale"), 1.3), "set_state: stan i szybkość")
	visual.set_state(&"Fly")
	_check(visual.state == &"Walk", "set_state: nieznany stan pominięty")
	visual.fire(&"attack")
	_check(visual.tree.get("parameters/attack/request") == AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE, "fire: akcja odpalona")
	visual.fire(&"nope")
	var loops: bool = (model.get_node("AnimationPlayer") as AnimationPlayer).get_animation(&"Walk").loop_mode == Animation.LOOP_LINEAR
	_check(loops, "klipy z listy looped zapętlone")
	visual.queue_free()
	model.queue_free()


func _test_farmer() -> void:
	var model := (load("res://art/models/player.glb") as PackedScene).instantiate() as Node3D
	add_child(model)
	var animator := PlayerAnimatorV1.new()
	add_child(animator)
	_check(animator.setup(model), "farmer: setup")
	var blend := animator.tree.tree_root as AnimationNodeBlendTree
	var names := [&"Idle", &"Run", &"Sprint", &"Jump", &"Dash", &"loco", &"speed", &"shoot", &"shoot_clip"]
	_check(names.all(func(n: StringName) -> bool: return blend.has_node(n)), "farmer: węzły drzewa jak przed etapem 3 %s" % [names])
	var loco := blend.get_node(&"loco") as AnimationNodeTransition
	var shot := blend.get_node(&"shoot") as AnimationNodeOneShot
	_check(is_equal_approx(loco.xfade_time, 0.15) and loco.input_count == 5, "farmer: przejścia 0,15 s, 5 stanów")
	_check(is_equal_approx(shot.fadein_time, 0.03) and is_equal_approx(shot.fadeout_time, 0.12), "farmer: strzał 0,03 / 0,12 s")
	_check(FARMER_SHOOT_PATHS.all(func(p: String) -> bool: return shot.is_path_filtered(NodePath(p)))
		and _filter_count(shot) == FARMER_SHOOT_PATHS.size(), "farmer: filtr strzału = 9 kości górnej połowy jak przed etapem 3")
	var player := model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	_check(PlayerAnimatorV1.V1_LOOPED.all(func(n: StringName) -> bool: return player.get_animation(n).loop_mode == Animation.LOOP_LINEAR),
		"farmer: Idle, Run, Sprint zapętlone")
	var clips_ok := PlayerAnimatorV1.V1_STATES.all(func(n: StringName) -> bool: return player.has_animation(n)) and player.has_animation(&"Shoot")
	_check(clips_ok, "farmer: model ma klipy wszystkich stanów i strzału")
	var skel := animator.skeleton()
	var mapped_ok := true
	for key: StringName in PlayerAnimatorV1.BONES:
		mapped_ok = mapped_ok and animator.bone(key) == skel.find_bone(PlayerAnimatorV1.BONES[key]) and animator.bone(key) >= 0
	_check(mapped_ok, "farmer: bone() po nazwie z profilu trafia w kość farmera (%d kości)" % PlayerAnimatorV1.BONES.size())
	_check(animator.state == &"Idle", "farmer: stan początkowy Idle")
	animator.shoot()
	_check(animator.tree.get("parameters/shoot/request") == AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE, "farmer: shoot() odpala strzał")
	animator.set_seated(true)
	var thigh := skel.find_bone("thigh.L")
	var bent := skel.get_bone_pose_rotation(thigh).angle_to(skel.get_bone_rest(thigh).basis.get_rotation_quaternion())
	_check(not animator.tree.active and bent > deg_to_rad(60.0), "farmer: poza siedząca (udo zgięte o %.0f°)" % rad_to_deg(bent))
	animator.set_seated(false)
	_check(animator.tree.active and animator.state == &"Idle", "farmer: wstaje, wraca do Idle")
	animator.queue_free()
	model.queue_free()


func _test_farmer_v2() -> void:
	var holder := Node3D.new()
	add_child(holder)
	var model := (load(Player.FARMER_V2) as PackedScene).instantiate() as Node3D
	holder.add_child(model)
	var animator := PlayerAnimator.new()
	holder.add_child(animator)
	_check(animator.setup(model), "farmer v2: setup")
	var blend := animator.tree.tree_root as AnimationNodeBlendTree
	var nodes: Array = PlayerAnimator.STATES.duplicate()
	for state_name: StringName in PlayerAnimator.SYNC:
		nodes.append(StringName("seek_%s" % state_name))
	nodes.append_array([&"loco", &"speed", &"land", &"shoot", &"land_clip", &"shoot_clip"])
	_check(nodes.all(func(n: StringName) -> bool: return blend.has_node(n)), "farmer v2: węzły drzewa (stany, seek_ cykli kroku, akcje)")
	var player := model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var missing := PlayerAnimator.STATES.filter(func(n: StringName) -> bool: return not player.has_animation(animator.clip_of(n)))
	_check(missing.is_empty() and player.has_animation(&"Pistol_Shoot") and player.has_animation(&"Jump_Land"),
		"farmer v2: klipy UAL wszystkich stanów i akcji %s" % [missing])
	_check(PlayerAnimator.LOOPED.all(func(n: StringName) -> bool: return player.get_animation(animator.clip_of(n)).loop_mode == Animation.LOOP_LINEAR),
		"farmer v2: cykle zapętlone")
	_check(animator.bones.is_empty() and animator.bone(&"LeftUpperLeg") >= 0, "farmer v2: bez mapy kości (nazwy z profilu)")
	var shot := blend.get_node(&"shoot") as AnimationNodeOneShot
	_check(_filter_count(shot) == 10 and shot.is_path_filtered(NodePath("%GeneralSkeleton:RightUpperArm"))
		and not shot.is_path_filtered(NodePath("%GeneralSkeleton:LeftUpperLeg")),
		"farmer v2: filtr strzału = %d kości górnej połowy, ścieżkami klipu" % _filter_count(shot))
	var land := blend.get_node(&"land") as AnimationNodeOneShot
	_check(not land.filter_enabled, "farmer v2: lądowanie na całym ciele")
	var skel := animator.skeleton()
	var order := []
	for child in skel.get_children():
		if child is SkeletonModifier3D:
			order.append(String(child.name))
	_check(order.slice(0, 2) == ["BodyLayers", "FootPlanter"] and order.has("LookHead") and order.back() == "Springs",
		"farmer v2: modyfikatory po kolei %s" % [order])
	_check(animator.body_layers.planter == animator.foot_planter, "farmer v2: pochylenie ciała i przysiad idą przez stopy")
	await get_tree().process_frame
	await get_tree().process_frame
	var moved := await _shot_moves(animator)
	_check(moved[0] > 25.0 and moved[1] < 8.0, "farmer v2: strzał rusza ręką (%.0f°), nie nogą (%.0f°)" % moved)
	# Siedzenie: klip jazdy, biodra na wysokości jak w pozie spoczynkowej (miejsce w pojeździe liczone od bioder).
	var hips := animator.bone(&"Hips")
	var rest_y := skel.get_bone_global_rest(hips).origin.y
	animator.set_seated(true)
	await get_tree().create_timer(0.5).timeout
	var hip_y := (model.transform * skel.get_bone_global_pose(hips)).origin.y
	var thigh := animator.bone(&"LeftUpperLeg")
	var knee := skel.get_bone_global_pose(animator.bone(&"LeftLowerLeg")).origin
	var hip := skel.get_bone_global_pose(thigh).origin
	_check(animator.state == &"Seat" and animator.tree.active and absf(hip_y - rest_y) < 0.08,
		"farmer v2: siedzi w klipie jazdy, biodra %.2f m (spoczynek %.2f m)" % [hip_y, rest_y])
	_check(knee.z - hip.z > 0.25 and absf(knee.y - hip.y) < 0.2, "farmer v2: uda poziomo do przodu")
	animator.set_seated(false)
	_check(is_zero_approx(model.position.y) and animator.state == &"Idle", "farmer v2: wstaje, model wraca na ziemię, Idle")
	holder.queue_free()


## Strzał z miejsca: największy obrót prawego ramienia i lewego uda względem pozy sprzed strzału (stopnie).
func _shot_moves(animator: PlayerAnimator) -> Array:
	var skel := animator.skeleton()
	var bones := [animator.bone(&"RightUpperArm"), animator.bone(&"LeftUpperLeg")]
	await get_tree().create_timer(0.3).timeout
	var before := bones.map(func(b: int) -> Quaternion: return skel.get_bone_pose_rotation(b))
	var most := [0.0, 0.0]
	animator.shoot()
	for i in 30:
		await get_tree().process_frame
		for k in 2:
			most[k] = maxf(most[k], rad_to_deg((before[k] as Quaternion).angle_to(skel.get_bone_pose_rotation(bones[k]))))
	return most


func _filter_count(node: AnimationNode) -> int:
	var filters = node.get("filters")
	return (filters as Array).size() if filters is Array else -1


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok   ", label)
	else:
		_failures += 1
		printerr("  FAIL ", label)

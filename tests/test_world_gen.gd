extends Node
## Generatory świata z ziarna: hierarchia ziaren (Seeds), siatka rozsiewu (ScatterGrid), obiekty ProcGen
## (drzewa, krzewy, skały, grzyby, góry) z poziomami szczegółów i materiałami, detale lasu i bagna
## (DetailGen), stare drzewa (TreeGenerator), horyzont gór (MountainRange).
## Zasada świata: to samo ziarno = ten sam świat, inne ziarno = inny.
## Uruchom:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/test_world_gen.tscn

const TEST_SAVE := "user://test_world_gen_save.json"

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	GameState.save_path = TEST_SAVE
	_test_seeds()
	_test_scatter_grid()
	_test_proc_gen()
	_test_detail_gen()
	_test_tree_generator()
	await _test_mountains()

	GameState.reset()
	GameState.save_path = GameState.SAVE_PATH
	if _failures == 0:
		print("TESTY OK")
	else:
		printerr("TESTY: %d błędów" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


# --- Ziarna ------------------------------------------------------------------

func _test_seeds() -> void:
	var a := Seeds.derive(5, "trees")
	_check(a == Seeds.derive(5, "trees") and a > 0, "ziarno: to samo wejście daje to samo ziarno")
	_check(a != Seeds.derive(5, "rocks") and a != Seeds.derive(6, "trees") and a != Seeds.derive(5, "trees", 1), "ziarno: inna nazwa, rodzic albo indeks daje inne ziarno")
	var seen := {}
	var bad := 0
	for i in 2000:
		var s := Seeds.derive(i * 7919 - 1000, "obj", i)
		if s <= 0 or s > 0x7FFFFFFF:
			bad += 1
		seen[s] = true
	_check(bad == 0, "ziarno: zawsze dodatnie i 31-bitowe")
	_check(seen.size() == 2000, "ziarno: 2000 obiektów, 2000 różnych ziaren (%d)" % seen.size())
	_check(Seeds.derive(1 << 40, "x") != Seeds.derive(1, "x"), "ziarno: liczą się też wysokie bity rodzica")

	# Hierarchia: świat -> baza / wyprawa -> systemy.
	GameState.new_game(77)
	_check(Seeds.world() == 77 and Seeds.level() == Seeds.derive(77, "valley"), "baza: ziarno poziomu z ziarna świata")
	var run := GameState.start_run({}, {"biome": &"marsh"})
	_check(run.seed == Seeds.derive(77, "run", 1) and Seeds.level() == Seeds.derive(run.seed, "marsh"), "wyprawa: ziarno z numeru wyprawy i biomu")
	_check(Seeds.system("trees") == Seeds.derive(Seeds.level(), "trees"), "system: ziarno z ziarna poziomu")
	GameState.finish_run(true)
	var second := GameState.start_run({}, {"biome": &"marsh"})
	_check(second.seed != run.seed, "kolejna wyprawa ma inny teren")
	GameState.finish_run(true)
	_check(Seeds.level() == Seeds.derive(77, "valley"), "po wyprawie znowu ziarno bazy")
	GameState.new_game(77)
	_check(GameState.start_run({}, {"biome": &"marsh"}).seed == run.seed, "ten sam świat: te same wyprawy po kolei")
	GameState.finish_run(true)
	GameState.new_game()
	var w1 := GameState.world_seed
	GameState.new_game()
	_check(w1 > 0 and GameState.world_seed > 0 and w1 != GameState.world_seed, "nowa gra losuje nowy świat")


# --- Siatka rozsiewu ---------------------------------------------------------

func _test_scatter_grid() -> void:
	var grid := ScatterGrid.new(8.0)
	_check(grid.is_free(0, 0, 5.0), "pusta siatka: wszędzie wolno")
	grid.add(0, 0, 1.0)
	_check(not grid.is_free(1.3, 0, 0.4) and grid.is_free(1.5, 0, 0.4), "odstęp = suma promieni")
	_check(not grid.is_free(3.0, 0, 0.0, 4.0) and grid.is_free(4.5, 0, 0.0, 4.0), "min_gap, gdy większy niż promienie")
	grid.add(7.9, 20.0, 1.0)
	_check(not grid.is_free(8.6, 20.0, 0.5), "sąsiad w innej komórce siatki też się liczy")
	grid.add(100, 100, 20.0)
	_check(not grid.is_free(115, 100, 0.5) and grid.is_free(121, 100, 0.5), "duży obiekt sięga kilka komórek dalej")
	_check(not grid.is_free(-0.5, -0.5, 0.2), "ujemne współrzędne")


# --- ProcGen -----------------------------------------------------------------

func _test_proc_gen() -> void:
	var kinds := ProcGen.kinds()
	_check(kinds.size() >= 10, "ProcGen: %d rodzajów obiektów" % kinds.size())
	var empty: Array = []
	var no_lod: Array = []
	var no_material: Array = []
	var unstable: Array = []
	var same: Array = []
	var slow: Array = []
	for kind: StringName in kinds:
		_check(ProcGen.has_kind(kind), "ProcGen zna rodzaj %s" % kind)
		var seed := Seeds.derive(1, String(kind), 3)
		var started := Time.get_ticks_msec()
		var g := ProcGen.generate(kind, seed)
		var ms := Time.get_ticks_msec() - started
		if ms > 4000:
			slow.append("%s %d ms" % [kind, ms])
		if g.meshes.is_empty() or g.size.length() <= 0.0:
			empty.append(kind)
			continue
		var full := 0
		var lods := 0
		for mesh_name: String in g.meshes:
			var mesh := g.meshes[mesh_name] as Mesh
			if mesh == null or mesh.get_surface_count() == 0:
				empty.append("%s/%s" % [kind, mesh_name])
			if mesh_name.ends_with("_mid") or mesh_name.ends_with("_far"):
				lods += 1
			else:
				full += 1
				if ProcGen.material(String(g.materials.get(mesh_name, ""))) == null:
					no_material.append("%s/%s" % [kind, mesh_name])
		# Góry (tło) mają celowo jeden poziom szczegółów: zawsze są daleko.
		if full == 0 or (lods == 0 and not MountainGen.has_kind(kind)):
			no_lod.append(kind)
		if _signature(g) != _signature(ProcGen.generate(kind, seed)):
			unstable.append(kind)
		if _signature(g) == _signature(ProcGen.generate(kind, Seeds.derive(1, String(kind), 4))):
			same.append(kind)
	_check(empty.is_empty(), "ProcGen: każdy rodzaj ma niepuste siatki %s" % [empty])
	_check(no_lod.is_empty(), "ProcGen: pełna siatka i uproszczone poziomy szczegółów (poza górami) %s" % [no_lod])
	_check(no_material.is_empty(), "ProcGen: każda część ma materiał %s" % [no_material])
	_check(unstable.is_empty(), "ProcGen: to samo ziarno = ten sam obiekt %s" % [unstable])
	_check(same.is_empty(), "ProcGen: inne ziarno = inny kształt %s" % [same])
	_check(slow.is_empty(), "ProcGen: obiekt powstaje w mniej niż 4 s %s" % [slow])

	# Poziomy szczegółów: zasięgi widoczności po kolei, bez near tylko pełne siatki.
	var rock := ProcGen.generate(&"boulder", 11)
	var near := rock.instantiate(20.0, 90.0, 45.0)
	var ranges_ok := near.get_child_count() > 0
	for c in near.get_children():
		if c is GeometryInstance3D:
			var gi := c as GeometryInstance3D
			var want := Vector2(0, 20) if not (c.name.ends_with("_mid") or c.name.ends_with("_far")) else (Vector2(20, 45) if c.name.ends_with("_mid") else Vector2(45, 90))
			ranges_ok = ranges_ok and is_equal_approx(gi.visibility_range_begin, want.x) and is_equal_approx(gi.visibility_range_end, want.y)
	_check(ranges_ok, "poziomy szczegółów: pełny do 20 m, średni do 45 m, najlżejszy do 90 m")
	near.free()
	var plain := rock.instantiate()
	var only_full := plain.get_children().all(func(c: Node) -> bool: return not (c.name.ends_with("_mid") or c.name.ends_with("_far")))
	_check(plain.get_child_count() > 0 and only_full, "bez zasięgów: tylko pełne siatki")
	plain.free()


## Odcisk obiektu: nazwy siatek, liczby wierzchołków i obrys (zaokrąglony).
func _signature(g: GenMeshes) -> String:
	var parts: Array[String] = []
	var names := g.meshes.keys()
	names.sort()
	for mesh_name: String in names:
		var mesh := g.meshes[mesh_name] as Mesh
		var verts := 0
		for i in mesh.get_surface_count():
			verts += (mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var box := mesh.get_aabb()
		parts.append("%s:%d:%s:%s" % [mesh_name, verts, box.position.snappedf(0.001), box.size.snappedf(0.001)])
	return "|".join(parts)


# --- DetailGen ---------------------------------------------------------------

func _test_detail_gen() -> void:
	var material := func(_n: String, _k: String) -> Material: return StandardMaterial3D.new()
	var kinds: Array = DetailGen.FOREST + DetailGen.MARSH
	var bad: Array = []
	var same: Array = []
	for kind: String in kinds:
		var m := DetailGen.mesh(kind, 0, material)
		if m == null or m.get_surface_count() == 0:
			bad.append(kind)
			continue
		for i in m.get_surface_count():
			if m.surface_get_material(i) == null:
				bad.append("%s#%d bez materiału" % [kind, i])
		if _mesh_signature(m) == _mesh_signature(DetailGen.mesh(kind, 1, material)):
			same.append(kind)
	_check(bad.is_empty(), "DetailGen: %d rodzajów detali lasu i bagna, każdy z siatką i materiałami %s" % [kinds.size(), bad])
	_check(same.is_empty(), "DetailGen: warianty różnią się kształtem %s" % [same])
	# Bez pamięci: ten sam wariant od nowa wychodzi identycznie.
	var first := _mesh_signature(DetailGen.mesh("reeds", 2, material))
	DetailGen._cache.clear()
	_check(first == _mesh_signature(DetailGen.mesh("reeds", 2, material)), "DetailGen: ten sam wariant od nowa = ta sama siatka")
	_check(DetailGen.has_kind("fern_a") and DetailGen.has_kind("lily_a") and not DetailGen.has_kind("nope"), "DetailGen.has_kind")


func _mesh_signature(m: Mesh) -> String:
	var verts := 0
	for i in m.get_surface_count():
		verts += (m.surface_get_arrays(i)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var box := m.get_aabb()
	return "%d:%d:%s:%s" % [m.get_surface_count(), verts, box.position.snappedf(0.001), box.size.snappedf(0.001)]


# --- TreeGenerator (stare drzewa) --------------------------------------------

func _test_tree_generator() -> void:
	var bad: Array = []
	for species: StringName in TreeGenerator.SPECIES:
		var tree := TreeGenerator.build(species, 1234)
		var meshes := tree.find_children("*", "MeshInstance3D", true, false)
		var again := TreeGenerator.build(species, 1234)
		var other := TreeGenerator.build(species, 4321)
		if meshes.is_empty():
			bad.append("%s: puste" % species)
		elif _tree_signature(tree) != _tree_signature(again):
			bad.append("%s: inne przy tym samym ziarnie" % species)
		elif _tree_signature(tree) == _tree_signature(other):
			bad.append("%s: takie samo przy innym ziarnie" % species)
		tree.free()
		again.free()
		other.free()
	_check(bad.is_empty(), "TreeGenerator: %d gatunków, z ziarna, każde ziarno inne drzewo %s" % [TreeGenerator.SPECIES.size(), bad])


func _tree_signature(root: Node) -> String:
	var parts: Array[String] = []
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh:
			parts.append(_mesh_signature(mi.mesh))
	return "|".join(parts)


# --- Horyzont gór ------------------------------------------------------------

## Teren-atrapa dla MountainRange: płaski na wysokości 3 m.
class FlatGround:
	extends Node3D
	func height_at(_x: float, _z: float) -> float:
		return 3.0


func _test_mountains() -> void:
	GameState.new_game(31337)
	var first := await _build_range()
	var placed: Array = first.placed
	var kinds := placed.map(func(p: Array) -> StringName: return p[0])
	_check(placed.size() >= 10, "góry: dwa pasma, %d gór" % placed.size())
	_check(kinds.has(&"mount_arch") and kinds.has(&"mount_shell"), "góry: łuk i muszla jako punkty orientacyjne")
	var near_ok := true
	var far_ok := true
	var ground_ok := true
	for p: Array in placed:
		var pos: Vector3 = p[2]
		var r := Vector2(pos.x, pos.z).length()
		if p[5] == 1:
			near_ok = near_ok and r > first.near_radius * 0.9 and r < first.near_radius * 1.1
		elif p[5] == 2:
			far_ok = far_ok and r > first.far_radius * 0.9 and r < first.far_radius * 1.1
		ground_ok = ground_ok and is_equal_approx(pos.y, 3.0 - first.sink * float(p[4]))
	_check(near_ok and far_ok, "góry: bliższe pasmo ok. %d m, dalsze ok. %d m" % [first.near_radius, first.far_radius])
	_check(ground_ok, "góry stoją na terenie, zagłębione o sink")
	var layout := _layout(placed)
	first.get_parent().queue_free()
	await get_tree().process_frame

	var again := await _build_range()
	_check(_layout(again.placed) == layout, "góry: ten sam świat = ten sam horyzont")
	again.get_parent().queue_free()
	GameState.new_game(31338)
	var other := await _build_range()
	_check(_layout(other.placed) != layout, "góry: inny świat = inny horyzont")
	other.get_parent().queue_free()
	await get_tree().process_frame


func _build_range() -> MountainRange:
	var holder := Node3D.new()
	add_child(holder)
	var ground := FlatGround.new()
	ground.name = "Ground"
	holder.add_child(ground)
	var range := MountainRange.new()
	range.terrain = NodePath("../Ground")
	holder.add_child(range)
	await get_tree().process_frame
	return range


func _layout(placed: Array) -> String:
	return "|".join(placed.map(func(p: Array) -> String: return "%s:%d:%s" % [p[0], p[1], (p[2] as Vector3).snappedf(0.01)]))


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok   ", label)
	else:
		_failures += 1
		printerr("  FAIL ", label)

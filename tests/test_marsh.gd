extends Node
## @slow (pomijany przez tests/run_tests.ps1 -Quick)
## Bagna Mgieł (wersja testowa): losowy teren z wodą, kanałami i stawami, lądowisko na suchej kępie,
## Kościany Kurhan ze szkieletem, arena (błotne jezioro, ślady wleczenia), brodzenie w głębi,
## spowolnienie w wodzie, roślinność, ogniki i płaty mgły.
## Uruchom:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/test_marsh.tscn

const MARSH := preload("res://scenes/levels/expedition_marsh.tscn")
const MARSH_SCRIPT := preload("res://scripts/expedition/marsh_expedition.gd")
const TEST_SAVE := "user://test_marsh_save.json"
## Stałe ziarno świata: ta sama mapa przy każdym przebiegu. Inna mapa: `... res://tests/test_marsh.tscn -- seed=123`.
const WORLD_SEED := 1128

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


## Ziarno świata z argumentu `seed=N` (po `--`), domyślnie WORLD_SEED.
static func _seed_arg(fallback: int) -> int:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("seed="):
			return int(arg.trim_prefix("seed="))
	return fallback


func _run() -> void:
	var world := _seed_arg(WORLD_SEED)
	GameState.save_path = TEST_SAVE if world == WORLD_SEED else "user://test_marsh_save_%d.json" % world
	GameState.new_game(world)
	seed(world)  # zachowanie stworzeń (randf) też powtarzalne
	print("  (ziarno świata: %d)" % world)
	GameState.time_of_day = 0.45
	var farm_colors := _paddy_colors()  # zanim bagno cokolwiek przemaluje
	GameState.start_run({}, {"biome": &"marsh"})
	var started := Time.get_ticks_msec()
	var marsh := MARSH.instantiate()
	marsh.set("return_scene", "")
	add_child(marsh)
	var load_ms := Time.get_ticks_msec() - started
	print("  (ładowanie bagna: %d ms)" % load_ms)
	await _frames(3)

	var level := marsh.get_node("Level")
	var terrain := level.get_node("Terrain") as MarshTerrain
	var player := marsh.get_node("Player") as Player
	var beacon := level.get_node("EvacBeacon") as Node3D
	# Bonepicker śpi do swojego testu (inne testy przenoszą farmera po całej mapie, także na kurhan).
	var bird := marsh.get("bonepicker") as Bonepicker
	if bird:
		bird.process_mode = Node.PROCESS_MODE_DISABLED
	var elder := marsh.get("bogmaw") as BogmawElder
	if elder:
		elder.process_mode = Node.PROCESS_MODE_DISABLED
	# Reżyser nie wypuszcza stad sam (stado obok farmera psuło pomiary w innych testach); grupy wypuszczane ręcznie.
	var director := marsh.get("director") as SpawnDirector
	if director:
		director.enabled = false

	_check(load_ms < 6000, "bagno ładuje się w rozsądnym czasie (%d ms)" % load_ms)
	_check_map(marsh)

	# --- Gracz i woda ---
	var main: PackedVector2Array = terrain.channels[0]["points"]
	var mid := main[main.size() / 2]
	var deep_x := mid.x
	var deep_z := mid.y
	var rng := _fixed_rng(5)
	await _frames(20)
	var dist := Vector2(player.global_position.x - beacon.global_position.x, player.global_position.z - beacon.global_position.z).length()
	_check(dist < 5.0 and player.is_on_floor(), "gracz startuje przy latarni na suchej kępie")
	_check(is_equal_approx(player.terrain_multiplier, 1.0), "na suchym pełna prędkość")
	var shallow := terrain.random_spot(rng, -0.45, -0.3, 14.0, false)
	if shallow != Vector3.INF:
		player.global_position = terrain.floor_point(shallow.x, shallow.z) + Vector3(0, 0.5, 0)
		player.velocity = Vector3.ZERO
		await _frames(25)
		_check(player.terrain_multiplier < 0.8 and player.terrain_multiplier > 0.6, "płycizna spowalnia (x%.2f)" % player.terrain_multiplier)
	player.global_position = Vector3(deep_x, MarshTerrain.WADE_FLOOR + 0.6, deep_z)
	player.velocity = Vector3.ZERO
	await _frames(30)
	_check(player.terrain_multiplier < 0.5, "głębia mocno spowalnia (x%.2f)" % player.terrain_multiplier)
	_check(player.global_position.y > MarshTerrain.WADE_FLOOR - 0.3 and player.is_on_floor(), "w głębi farmer brodzi po pierś (stopy na %.2f m)" % player.global_position.y)
	_check(ExpeditionPrep.marsh_open(), "w buildzie testowym bagno dostępne na ekranie wyprawy")

	await _test_titans(marsh, terrain, player)
	await _test_leeches(marsh, terrain, player)
	await _test_creatures(marsh, terrain, player, rng)
	await _test_shoebill_basilisk(marsh, terrain, player, rng)
	await _test_deep(marsh, terrain, player)
	await _test_waders_tea(marsh, terrain, player)
	await _test_bonepicker(marsh, terrain, player)
	await _test_bogmaw(marsh, terrain, player)
	_test_stage_complete(marsh)

	marsh.queue_free()
	await _frames(2)
	await _check_stage_colors(farm_colors)
	if _failures == 0:
		print("TESTY OK")
	else:
		printerr("TESTY: %d błędów" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


## Każdy etap bagna od wczytania ma swój kolor (zielony, niebieski, czerwony), także gdy etapy idą po kolei,
## a po wyjściu wszystkie wspólne materiały (też pola ryżu na farmie) mają dawne wartości.
func _check_stage_colors(farm_colors: Dictionary) -> void:
	_check(MarshMood.STAGE_STYLES == [&"A", &"B", &"C"], "etapy bagna: zielony, niebieski, czerwony")
	_check(_paddy_colors() == farm_colors, "po etapie 1 pole ryżu na farmie ma dawne kolory")
	var clean := _marsh_colors()
	for stage: int in [2, 3, 1]:
		var run := GameState.start_run({}, {"biome": &"marsh", "level": stage, "any_level": true})
		var marsh := MARSH.instantiate()
		marsh.set("return_scene", "")
		add_child(marsh)
		var mood := marsh.get("mood") as MarshMood
		var terrain := marsh.get_node("Level/Terrain") as MarshTerrain
		var want: StringName = MarshMood.STAGE_STYLES[stage - 1]
		var line: Variant = terrain.water_material.get_shader_parameter("c_line")
		_check(run.level == stage and mood.style == want and line == MarshMood.MOODS[want]["accent"], "etap %d od wczytania w stylu %s" % [stage, want])
		await _frames(2)
		_check(mood.style == want, "etap %d zostaje w stylu %s" % [stage, want])
		marsh.queue_free()
		await _frames(2)
		_check(_paddy_colors() == farm_colors, "po etapie %d pole ryżu na farmie ma dawne kolory" % stage)
		var now := _marsh_colors()
		var changed := clean.keys().filter(func(key: String) -> bool: return now.get(key) != clean[key])
		_check(changed.is_empty(), "po etapie %d wspólne materiały mają dawne wartości %s" % [stage, changed.slice(0, 5)])


func _paddy_colors() -> Dictionary:
	var out := {}
	for part: String in ["Soil", "PaddyWater", "Sedge", "RiceLeaf", "RiceGrain"]:
		out[part] = _shader_values(MarshProps.material(part, "rice_paddy") as ShaderMaterial)
	return out


## Wartości parametrów wszystkich materiałów z pamięci MarshProps.
func _marsh_colors() -> Dictionary:
	var out := {}
	for key: String in MarshProps._materials:
		var mat := MarshProps._materials[key] as ShaderMaterial
		if mat:
			out[key] = _shader_values(mat)
	return out


static func _shader_values(mat: ShaderMaterial) -> Dictionary:
	var out := {}
	for u: Dictionary in mat.shader.get_shader_uniform_list():
		out[u["name"]] = mat.get_shader_parameter(u["name"])
	return out


## Układ mapy z generatora (bez gracza i walk): teren i woda, kurhan, arena, kolizja, znajdźki, roślinność, olbrzymy
## z korzeniami, łęgi pijawek, czaple, głębiny, projekt Waders, gniazdo Bonepickera. Te same sprawdzenia na wielu
## ziarnach świata: tests/test_marsh_seeds.tscn.
## Nastrój bagna (MarshMood): trzy style, styl z etapu, noc ciemniejsza od dnia, burza zagęszcza mgłę,
## po wyjściu materiały wspólne z farmą wracają do dawnych kolorów.
func _check_mood(marsh: Node, terrain: MarshTerrain) -> void:
	var mood := marsh.get("mood") as MarshMood
	_check(mood != null and mood.style == MarshMood.STAGE_STYLES[0], "nastrój bagna: styl etapu 1")
	var env := (marsh.get_node("WorldEnvironment") as WorldEnvironment).environment
	var dn := marsh.get("day_night") as DayNight
	var hazes := {}
	for id in MarshMood.STYLES:
		mood.set_style(id)
		dn.apply(0.45)
		var day := env.fog_light_color
		dn.apply(0.95)
		_check(env.fog_light_color.v < day.v * 0.6, "styl %s: noc ciemniejsza od dnia" % id)
		hazes[day] = true
		_check(terrain.water_material.get_shader_parameter("c_line") == MarshMood.MOODS[id]["accent"], "styl %s: brzeg wody w kolorze akcentu" % id)
	_check(hazes.size() == 3, "trzy style mają różną mgłę")
	dn.apply(0.45)
	var clear := env.fog_depth_end
	dn.look.apply(0.0, {"mix": 1.0, "fog_density": 0.035, "scale": 0.45, "light": Color.RED, "fog": Color(0.5, 0.15, 0.2)}, 0.0)
	_check(env.fog_depth_end < clear * 0.65, "burza zagęszcza mgłę (%.0f -> %.0f m)" % [clear, env.fog_depth_end])
	# Świecąca roślina, którą nastrój przemalował.
	var glow: ShaderMaterial = null
	var plain: Variant = null
	for m: ShaderMaterial in mood.get("_touched"):
		var was: Dictionary = mood.get("_touched")[m]
		if was.has("glow_color") and was["glow_color"] != m.get_shader_parameter("glow_color"):
			glow = m
			plain = was["glow_color"]
	mood.restore_materials()
	_check(glow != null and glow.get_shader_parameter("glow_color") == plain, "po wyjściu rośliny mają dawne kolory")
	mood.set_style(MarshMood.STAGE_STYLES[0])
	dn.apply(GameState.time_of_day)


## Kształty roślin (MarshFlora): wielkie rośliny, gęste pałki tylko w łęgach pijawek.
func _check_new_flora(level: Node) -> void:
	var giants := level.get_node("Titans") as MarshTitans
	var crowns := giants.find_children("Crown", "MeshInstance3D", true, false)
	var light := true
	for c: MeshInstance3D in crowns:
		var tris := 0
		for s in c.mesh.get_surface_count():
			tris += c.mesh.surface_get_array_index_len(s) / 3
		light = light and tris < 60000
	_check(crowns.size() == giants.titans.size() and light, "korony olbrzymów (%d, każda poniżej 60 tys. trójkątów)" % crowns.size())
	# Kurhan, gniazdo i znajdźki: rozmiar taki, jak zakłada kolizja, i lekka siatka.
	var sizes := {"m_rib": Vector3(7.8, 11.5, 4.5), "m_rib_broken": Vector3(7.8, 8.0, 3.7), "m_skull": Vector3(9.5, 6.5, 8.0), "m_nest": Vector3(5.0, 3.0, 5.0),
		"m_stump_a": Vector3(5.5, 5.0, 5.5), "m_item_iron": Vector3.ONE, "m_item_gland": Vector3.ONE, "m_item_bones": Vector3.ONE, "m_item_tooth": Vector3.ONE, "m_item_plan": Vector3.ONE}
	var wrong := []
	for kind: String in sizes:
		var m := MarshProps.mesh(kind)
		var tris := 0
		for s in m.get_surface_count():
			tris += m.surface_get_array_index_len(s) / 3
		var size := m.get_aabb().size
		var most: Vector3 = sizes[kind]
		if tris < 50 or tris > 12000 or size.x > most.x or size.y > most.y or size.z > most.z:
			wrong.append([kind, tris, size])
	_check(wrong.is_empty(), "nowe kości, gniazdo, pnie i znajdźki mają dobry rozmiar %s" % [wrong])
	# Stwory: dwie plamy koloru, które odcinają się od zieleni, i ciepły znak.
	var dull := []
	for key: String in MarshProps.COATS:
		var coat: Array = MarshProps.COATS[key]
		var lo: Color = coat[0]
		var part := key.split("|")
		if lo.g > maxf(lo.r, lo.b) * 0.85 or (coat[1] as Color).get_luminance() < lo.get_luminance() + 0.05 \
				or MarshProps.material(part[0], part[1]).get_shader_parameter("coat") != 1.0:
			dull.append(key)
	# Ostrzeżenia w każdej odmianie bagna mają inny kolor niż ziemia, a zamiana kolorów stworów trafia w istniejące materiały.
	var blend := []
	for id: StringName in MarshMood.STYLES:
		var warn: Color = MarshMood.WARN[id]
		var ground: Color = MarshMood.PAINT[id]["c_sedge"]
		if absf(warn.h - ground.h) < 0.08 or not MarshMood.BONE_MOSS.has(id):
			blend.append(id)
		for key: String in MarshMood.COATS[id]:
			if not MarshProps.MATERIALS.has(key.split("|")[0]):
				blend.append(key)
	_check(blend.is_empty(), "ostrzeżenia odcinają się od ziemi w odmianach bagna %s" % [blend])
	var leg := (load("res://art/models/marsh/shoebill.glb") as PackedScene).instantiate()
	var wide := true
	for mi: MeshInstance3D in leg.find_children("*", "MeshInstance3D", true, false):
		var fat := MarshProps._thicker(mi.mesh, "shoebill")
		wide = wide and fat != mi.mesh and fat.get_surface_count() == mi.mesh.get_surface_count() and fat.get_aabb().size.x > mi.mesh.get_aabb().size.x \
			and fat.surface_get_material(0) == mi.mesh.surface_get_material(0)
	leg.free()
	_check(wide, "pogrubienie stworów jest w siatce, więc błysk trafienia leży na wierzchu")
	_check(dull.is_empty(), "kolory stworów odcinają się od bagna %s" % [dull])
	# Lądowisko: mieści się w kolizji, nazwa węzła zostaje, przy ewakuacji ruszają pierścienie.
	var beacon := Node3D.new()
	var plain := Node3D.new()
	plain.name = "Model"
	beacon.add_child(plain)
	level.add_child(beacon)
	var leaving := [false]
	var pad := LandingPad.dress(beacon, func() -> bool: return leaving[0])
	var box := (pad.get_node("Body") as MeshInstance3D).mesh.get_aabb()
	_check(beacon.get_node_or_null("Model") == pad and box.end.y > 4.0 and box.end.y < 4.6 and box.end.x < 3.9 and box.end.z < 3.9, "nowe lądowisko w miejscu starego %s" % box)
	pad._process(1.0)
	var calm: bool = (pad._rings[0] as Node3D).visible
	leaving[0] = true
	pad._process(1.0)
	_check(not calm and (pad._rings[0] as Node3D).visible, "pierścienie nad lądowiskiem tylko w czasie ewakuacji")
	var beam := EvacBeam.new()
	beacon.add_child(beam)
	beam.slim()
	_check((beam.mesh as CylinderMesh).bottom_radius < 1.0, "słup światła zwężony")
	beacon.free()
	var fresh := level.get_node("Details") as MarshDetails
	var n := fresh.placed
	_check(int(n.get("m_grass", 0)) > 500 and int(n.get("m_bell", 0)) > 60 and int(n.get("m_lily", 0)) > 100, "nowa roślinność: trawa, kwiaty, lilie %s" % [n])
	_check(int(n.get("m_bell_giant", 0)) >= 8 and int(n.get("m_curl_giant", 0)) >= 8 and int(n.get("m_grass_giant", 0)) >= 30, "wielkie rośliny stoją na mapie")
	_check(int(n.get("m_reeds", 0)) > 40 and int(n.get("m_reeds_safe", 0)) > 40, "szpony w łęgach pijawek, paciorki poza nimi")
	var lying := 0
	for list: Array in (fresh.get("_chunks")["m_reeds_safe"] as Dictionary).values():
		for at: Transform3D in list:
			for bed in (level.get_node("Terrain") as MarshTerrain).leech_beds:
				if Vector2(at.origin.x - bed.x, at.origin.z - bed.y).length() < bed.z:
					lying += 1
	_check(lying == 0, "paciorki nie rosną w łęgach (%d)" % lying)
	_check(int(n.get("m_stilt", 0)) >= 5 and int(n.get("m_fan", 0)) >= 30 and int(n.get("m_mound", 0)) >= 15, "drzewa na szczudłach i krzewy")
	var terrain := level.get_node("Terrain") as MarshTerrain
	var clear := true
	for f in fresh.trunks:
		clear = clear and not terrain.in_titan(f.x, f.z) and not terrain.near_root(f.x, f.z) and not terrain.near_pad(f.x, f.z, f.w)
	_check(clear, "nowe pnie nie stoją w korzeniach olbrzymów ani na lądowisku")
	# Przejścia: między pniami jest albo co najmniej 1,6 m, albo nic (dwie bryły jednego krzewu Kłąb zachodzą na siebie).
	var narrow := 0
	var joined := 0
	for i in fresh.trunks.size():
		for j in range(i + 1, fresh.trunks.size()):
			var a := fresh.trunks[i]
			var b := fresh.trunks[j]
			var gap := Vector2(a.x - b.x, a.z - b.z).length() - a.w - b.w
			if gap < 0.0:
				joined += 1
			elif gap < 1.6:
				narrow += 1
	_check(narrow == 0 and joined <= int(n.get("m_mound", 0)), "między pniami da się przejść (za wąsko: %d, zachodzi: %d)" % [narrow, joined])
	for kind: String in MarshFlora.KINDS:
		var size := (MarshProps.mesh(kind)).get_aabb().size
		if kind == "m_stilt":
			_check(size.y > 20.0 and size.y < 30.0, "drzewo na szczudłach: %.1f m" % size.y)
		if kind.ends_with("_giant"):
			_check(size.y > 3.5 and size.y < 12.0, "%s: wysokość %.1f m" % [kind, size.y])


func _check_map(marsh: Node) -> void:
	var level := marsh.get_node("Level")
	_check_new_flora(level)
	var terrain := level.get_node("Terrain") as MarshTerrain

	# --- Teren i woda ---
	var pad := terrain.pad_point()
	var pad_ok := pad.y > 0.2
	for offset in [Vector2(5, 0), Vector2(-5, 3), Vector2(0, -6), Vector2(4, 4)]:
		var h := terrain.mesh_height_at(terrain.pad_center.x + offset.x, terrain.pad_center.y + offset.y)
		if absf(h - pad.y) > 0.3 or h < 0.1:
			pad_ok = false
	_check(pad_ok, "lądowisko na suchej, płaskiej kępie (%.2f m nad wodą)" % pad.y)
	var dry := terrain.dry_fraction()
	_check(dry > 0.25 and dry < 0.7, "kępy i woda w rozsądnych proporcjach (sucho %d%%)" % int(dry * 100))
	var main: PackedVector2Array = terrain.channels[0]["points"]
	var mid := main[main.size() / 2]
	_check(terrain.mesh_height_at(mid.x, mid.y) < -2.0, "główny kanał jest głęboki (%.1f m)" % terrain.mesh_height_at(mid.x, mid.y))
	_check(terrain.channels.size() >= 4 and terrain.pools.size() >= 4, "odnogi (%d) i stawy (%d)" % [terrain.channels.size() - 1, terrain.pools.size()])
	var pool_deep := true
	for pool in terrain.pools:
		if terrain.mesh_height_at(pool.x, pool.y) > -1.8:
			pool_deep = false
	_check(pool_deep, "stawy są głębokie")
	_check(is_equal_approx(terrain.water_depth(mid.x, mid.y), -terrain.mesh_height_at(mid.x, mid.y)), "głębokość wody liczona od poziomu Y = 0")

	# Kurhan i arena.
	var b := terrain.barrow
	var top_h := terrain.mesh_height_at(b.x, b.y)
	_check(top_h > 9.0, "Kościany Kurhan wysoki (%.1f m)" % top_h)
	_check(Vector2(b.x, b.y).distance_to(terrain.pad_center) > 110.0, "kurhan daleko od lądowiska (%.0f m)" % Vector2(b.x, b.y).distance_to(terrain.pad_center))
	var a := terrain.arena
	_check(terrain.mesh_height_at(a.x, a.y) < -1.0, "misa areny poniżej wody")
	var bank := 0.0  # średnia z 8 kierunków (pojedynczy punkt bywa w kanale albo w dołku)
	for k in 8:
		var dir := Vector2.from_angle(TAU * k / 8.0)
		bank += terrain.mesh_height_at(a.x + dir.x * (a.z + 5.0), a.y + dir.y * (a.z + 5.0)) / 8.0
	_check(bank > 0.15, "brzeg areny z błota nad wodą (%.2f m)" % bank)
	_check(Vector2(a.x, a.y).distance_to(terrain.pad_center) > 100.0, "arena daleko od lądowiska")
	_check(terrain.grooves.size() == 3, "trzy ślady wleczenia do areny")
	# Początek środkowego śladu leży na równym błotnym brzegu areny: obok (poza bruzdami) teren jest wyżej.
	var g: PackedVector2Array = terrain.grooves[1]
	var gs := g[0]
	var side := Vector2(-(g[2] - g[0]).normalized().y, (g[2] - g[0]).normalized().x) * 3.2
	# średnia z obu stron (samo nachylenie terenu nie zjada bruzdy)
	var dip := (terrain.height_at(gs.x + side.x, gs.y + side.y) + terrain.height_at(gs.x - side.x, gs.y - side.y)) * 0.5 - terrain.height_at(gs.x, gs.y)
	_check(dip > 0.04, "ślad wleczenia to bruzda w błocie (%.2f m)" % dip)
	_check(level.get_node_or_null("Terrain/Water") != null and level.get_node_or_null("Terrain/MudLake") != null, "woda i błotne jezioro")

	# Kolizja: na ziemi zgodna z siatką, w głębi dno do brodzenia.
	var space := (marsh as Node3D).get_world_3d().direct_space_state
	var worst := 0.0
	var rng := _fixed_rng(5)
	var deep_x := mid.x
	var deep_z := mid.y
	for i in 40:
		var x := roundf(rng.randf_range(-150, 150) / terrain.cell) * terrain.cell
		var z := roundf(rng.randf_range(-150, 150) / terrain.cell) * terrain.cell
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 200, z), Vector3(x, -100, z), 1))
		if hit.is_empty() or not (hit["collider"] as Node).is_in_group("terrain"):
			continue
		worst = maxf(worst, absf(hit["position"].y - terrain.walk_height(x, z)))
	_check(worst < 0.6, "kolizja zgadza się z terenem (max %.2f m)" % worst)
	# promień w dół do dna (korzenie-mosty olbrzymów nad kanałem pomija)
	var skip: Array[RID] = []
	var deep_hit := {}
	for attempt in 8:
		deep_hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(deep_x, 50, deep_z), Vector3(deep_x, -50, deep_z), 1, skip))
		if deep_hit.is_empty() or (deep_hit["collider"] as Node).is_in_group("terrain"):
			break
		skip.append(deep_hit["rid"])
	_check(not deep_hit.is_empty() and absf(deep_hit["position"].y - MarshTerrain.WADE_FLOOR) < 0.3, "w głębi da się brodzić (dno na %.2f m)" % (deep_hit["position"].y if not deep_hit.is_empty() else INF))

	# --- Zawartość ---
	var titans := level.get_node("Titans") as MarshTitans
	var plans := level.get_children().filter(func(n: Node) -> bool: return n is Pickup and (n as Pickup).kind == "plan")
	_check(plans.size() == 1 and (plans[0] as Pickup).plan_id == &"plan_waders", "projekt Waders leży na bagnie")
	var pickups := level.get_children().filter(func(n: Node) -> bool: return n is Pickup and (n as Pickup).kind != "plan")
	var expected := MARSH_SCRIPT.MARSH_PICKUPS + MARSH_SCRIPT.MARSH_NIGHT_PICKUPS + 1 + titans.titans.size() * MARSH_SCRIPT.TITAN_LOOT
	_check(pickups.size() == expected, "znajdźki (%d, w tym %d na konarach olbrzymów)" % [pickups.size(), titans.titans.size()])
	var in_water := 0
	var buried := 0
	var on_limbs := 0
	for p: Pickup in pickups:
		if p.global_position.y > 15.0:  # na konarze olbrzyma
			on_limbs += 1
			continue
		var h := terrain.mesh_height_at(p.global_position.x, p.global_position.z)
		if h < 0.0:
			in_water += 1
			if absf(p.global_position.y - MarshTerrain.WATER_Y) > 0.1:
				buried += 1
		elif absf(p.global_position.y - h) > 0.05:
			buried += 1
	_check(buried == 0, "znajdźki leżą na kępach albo na wodzie")
	_check(on_limbs == titans.titans.size(), "na konarze każdego olbrzyma leży znajdźka (%d)" % on_limbs)
	_check(in_water > 3, "część znajdziek w płyciźnie (%d)" % in_water)

	var details := level.get_node("Details") as MarshDetails
	var total := 0
	for k in details.placed:
		total += int(details.placed[k])
	_check(details.placed.keys().size() >= 16 and total > 3000, "roślinność bagna: %d rodzajów, %d sztuk" % [details.placed.keys().size(), total])
	var kinds := details.placed
	_check(int(kinds.get("m_root_s", 0)) + int(kinds.get("m_root_m", 0)) + int(kinds.get("m_root_l", 0)) > 100, "nowe pnie Blackroot %s" % [kinds])
	_check(int(kinds.get("m_weep_s", 0)) + int(kinds.get("m_weep_l", 0)) >= 12, "nowe wierzby Weeping Mire")
	_check(int(kinds.get("m_gnarl", 0)) > 50, "nowe drzewa-sylwetki (%d)" % int(kinds.get("m_gnarl", 0)))
	_check(int(kinds.get("m_grass_dry", 0)) > 50, "sucha trawa na kurhanie (%d)" % int(kinds.get("m_grass_dry", 0)))
	_check_mood(marsh, terrain)

	var landmarks := level.get_node("Landmarks") as MarshLandmarks
	_check(landmarks.ribs.size() == MarshLandmarks.RIBS * 2, "szkielet: %d żeber" % landmarks.ribs.size())
	_check(landmarks.skull != null and landmarks.stumps.size() >= 5, "czaszka i obgryzione pnie przy arenie")
	var lights := level.get_node("Lights") as MarshLights
	_check(lights.wisps.size() >= 10, "ogniki nad płycizną (%d)" % lights.wisps.size())
	var env := (marsh.get_node("WorldEnvironment") as WorldEnvironment).environment
	_check(not env.volumetric_fog_enabled and marsh.find_child("LookAir", true, false) != null, "płaty mgły zamiast mgły wolumetrycznej")
	_check(env.ssr_enabled, "odbicia w wodzie (SSR)")

	_check_titan_layout(marsh, terrain)
	_check_spots_layout(marsh, terrain)


## Olbrzymy Mire Titan (poprawka autora 2026-11-25): rozstawienie, korzenie-mosty, wejście po hubach na konar.
func _check_titan_layout(marsh: Node, terrain: MarshTerrain) -> void:
	var titans := marsh.get_node("Level/Titans") as MarshTitans
	_check(terrain.titans.size() >= 4 and titans.titans.size() == terrain.titans.size(), "olbrzymy Mire Titan na mapie (%d)" % titans.titans.size())
	var spaced := true
	var pair := false
	for i in terrain.titans.size():
		for j in range(i + 1, terrain.titans.size()):
			var d: float = (terrain.titans[i]["pos"] as Vector2).distance_to(terrain.titans[j]["pos"])
			spaced = spaced and d >= 70.0
			pair = pair or d <= MarshTitans.NEIGHBOR_RANGE
	_check(spaced, "olbrzymy co najmniej 70 m od siebie")
	var kinds := {}
	var roots := 0
	var bridge_ok := true
	var bridges := 0
	var through := 0
	var worst_bridge := INF
	for t: Dictionary in titans.titans:
		for r: Dictionary in t["roots"]:
			roots += 1
			kinds[r["kind"]] = int(kinds.get(r["kind"], 0)) + 1
			var pts: PackedVector3Array = r["points"]
			var body := _without_tail(pts, 10.0)  # bez końca, który wbija się w bagno (ostatnie ok. 9 m)
			if r["kind"] == "channel":
				# nad najgłębszym miejscem pod korzeniem korzeń jest wysoko nad wodą (most); także między punktami
				# korzenia (co ok. 3,5 m), bo wąska odnoga kanału mieści się między nimi
				var deepest := Vector3(0, 0, INF)  # x, z w świecie: punkt na korzeniu; z = wysokość terenu pod nim
				var deepest_y := 0.0
				for k in maxi(body - 1, 0):
					for s in 6:
						var q := pts[k].lerp(pts[k + 1], s / 6.0)
						var h := terrain.mesh_height_at(q.x, q.z)
						if h < deepest.z:
							deepest = Vector3(q.x, q.z, h)
							deepest_y = q.y
				if deepest.z < -1.2:
					bridges += 1
					worst_bridge = minf(worst_bridge, deepest_y)
					bridge_ok = bridge_ok and deepest_y > 3.0
			# korzeń nigdzie nie przebija ziemi (poza końcem, który się w nią wbija)
			for k in body:
				if pts[k].y < terrain.mesh_height_at(pts[k].x, pts[k].z):
					through += 1
	_check(roots >= titans.titans.size() * 8, "korzenie olbrzymów (%d)" % roots)
	_check(bridges >= titans.titans.size() - 1 and bridge_ok, "korzenie-mosty łukiem nad kanałami (%d, najniższy %.1f m nad wodą)" % [bridges, worst_bridge])
	_check(through == 0, "korzenie nie przebijają ziemi (%d punktów pod ziemią)" % through)
	_check(not pair or int(kinds.get("tree", 0)) >= 2, "sąsiednie olbrzymy łączą korzenie (%d)" % int(kinds.get("tree", 0)))
	_check(int(kinds.get("stair", 0)) == titans.titans.size(), "pod pierwszą hubę każdego olbrzyma dochodzi korzeń")
	_check(terrain.root_segment_count() > roots * 10, "korzenie zgłoszone w terenie (%d odcinków)" % terrain.root_segment_count())
	var details := marsh.get_node("Level/Details") as MarshDetails
	var trunk_clear := true
	for tr in details.trunks:
		if terrain.in_titan(tr.x, tr.z) or terrain.near_root(tr.x, tr.z):
			trunk_clear = false
	_check(trunk_clear, "drzewa bagna nie rosną w pniach ani w korzeniach olbrzymów")
	if titans.titans.is_empty():
		return
	var t0: Dictionary = titans.titans[0]
	# Wejście: z wierzchu korzenia wejściowego przy pniu da się wskoczyć na pierwszą hubę (do ok. 1,5 m wyżej).
	var stair: Dictionary = (t0["roots"] as Array).filter(func(r: Dictionary) -> bool: return r["kind"] == "stair")[0]
	var sp: PackedVector3Array = stair["points"]
	var sr: PackedFloat32Array = stair["radii"]
	var shelves: Array[Vector3] = t0["shelves"]
	var first := shelves[0]
	for sh in shelves:
		if sh.y < first.y:
			first = sh
	var rise := first.y - (sp[0].y + sr[0])
	_check(rise > -1.0 and rise < 1.5, "z korzenia wejściowego na pierwszą hubę: %.2f m w górę" % rise)
	var steps_ok := true
	var sorted_sh := shelves.duplicate()
	sorted_sh.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y < b.y)
	for i in range(1, sorted_sh.size()):
		if sorted_sh[i].y - sorted_sh[i - 1].y > 1.45:
			steps_ok = false
	_check(steps_ok and sorted_sh.size() >= 10, "huby-schody co najwyżej 1,45 m (%d stopni do %.0f m)" % [sorted_sh.size(), sorted_sh[-1].y])
	# Najwyższa huba styka się z najniższym konarem: z niej wchodzi się na konar (wierzch najwyżej 1,5 m wyżej, bok blisko).
	var top_sh: Vector3 = sorted_sh[-1]
	var reach := INF
	var climb := 0.0
	for limb: Array in t0["limbs"]:
		var lp: PackedVector3Array = limb[0]
		var lr: PackedFloat32Array = limb[1]
		for q in lp.size():
			var up := lp[q].y + lr[q] - top_sh.y
			if up < -1.0 or up > 1.5:
				continue  # inny konar, za wysoko albo za nisko
			var gap := Vector2(lp[q].x - top_sh.x, lp[q].z - top_sh.z).length() - lr[q]
			if gap < reach:
				reach = gap
				climb = up
	# huba ma kolizję o promieniu >= 2,3 m wokół środka: od jej brzegu do boku konaru najwyżej ok. 1,5 m (skok)
	_check(reach - 2.3 < 1.6, "z najwyższej huby na konar: %.1f m od brzegu huby, %.2f m w górę" % [reach - 2.3, climb])


## Rozstawienie reszty etapu: łęgi pijawek, czaple, głębiny, projekt Waders, gniazdo Bonepickera, wejście na arenę.
func _check_spots_layout(marsh: Node, terrain: MarshTerrain) -> void:
	var beds: Array = marsh.get("leech_beds")
	_check(marsh.get("leeches") != null and beds.size() >= 10, "łęgi pijawek w płyciznach (%d)" % beds.size())
	var shallow := beds.all(func(b: LeechBed) -> bool: return terrain.water_depth(b.center.x, b.center.z) > 0.1)
	var stocked := beds.all(func(b: LeechBed) -> bool: return b.leeches.size() >= 5)
	_check(shallow and stocked, "w każdym łęgu 5-7 pijawek, łęgi w wodzie")
	var details := marsh.get_node("Level/Details") as MarshDetails
	_check(int(details.placed.get("m_reeds", 0)) > 40, "w łęgach stoją szpony (%d)" % int(details.placed.get("m_reeds", 0)))

	var birds: Array = marsh.get("shoebills")
	_check(birds.size() >= 8, "Stilt Shoebille w płyciznach (%d)" % birds.size())
	var wet := birds.all(func(b: StiltShoebill) -> bool: var h := terrain.mesh_height_at(b.global_position.x, b.global_position.z); return h < -0.1 and h > -0.7)
	_check(wet, "czaple stoją w płyciźnie")

	var spots: Array = marsh.get("deep_spots")
	var films := spots.filter(func(s: DeepSpot) -> bool: return s.kind == "iron")
	_check(films.size() >= 6 and films.size() <= 10, "tęczowe kożuchy na głębinach (%d)" % films.size())
	var deep := films.all(func(s: DeepSpot) -> bool: return terrain.water_depth(s.global_position.x, s.global_position.z) > 1.1)
	_check(deep, "kożuchy leżą na głębokiej wodzie")
	_check(spots.filter(func(s: DeepSpot) -> bool: return s.kind == "crate").size() == 1, "jedna zatopiona skrzynia")

	# Projekt Waders: na najwyższej hubie olbrzyma, przed dziuplą (do 4 m od niej).
	var titans := marsh.get_node("Level/Titans") as MarshTitans
	var plans := marsh.get_node("Level").get_children().filter(func(n: Node) -> bool: return n is Pickup and (n as Pickup).kind == "plan")
	var on_top := false
	for t: Dictionary in titans.titans:
		var shelves: Array[Vector3] = t["shelves"]
		var top := shelves[0]
		for sh in shelves:
			if sh.y > top.y:
				top = sh
		if not plans.is_empty() and (plans[0] as Node3D).global_position.distance_to(top) < 0.5 and (t["hollow"] as Vector3).distance_to(top) < 4.5:
			on_top = true
	_check(on_top, "projekt leży na najwyższej hubie, przed dziuplą")

	var nest := marsh.get("nest") as BoneNest
	_check(nest != null, "gniazdo Bonepickera na mapie")
	if nest:
		var np := nest.global_position
		_check(terrain.in_barrow(np.x, np.z) and terrain.water_depth(np.x, np.z) <= 0.0, "gniazdo z kości na suchym zboczu kurhanu")
		var near_rib := 99.0
		for rib in (marsh.get_node("Level/Landmarks") as MarshLandmarks).ribs:
			near_rib = minf(near_rib, Vector2(rib.global_position.x - np.x, rib.global_position.z - np.z).length())
		_check(near_rib > 5.0 and near_rib < 16.0, "gniazdo obok żeber olbrzyma (%.1f m do najbliższego)" % near_rib)

	# Arena: ślady wleczenia (droga do bossa) bez pni, brzeg od strony lądowiska z wolnym wejściem na błoto.
	var landmarks := marsh.get_node("Level/Landmarks") as MarshLandmarks
	var blocked := 0
	for st in landmarks.stumps:
		for g: PackedVector2Array in terrain.grooves:
			if _poly_dist(Vector2(st.global_position.x, st.global_position.z), g) < 2.5:
				blocked += 1
				break
	_check(blocked == 0, "ślady wleczenia bez obgryzionych pni na drodze (%d)" % blocked)
	_check(_arena_bank(marsh, terrain) != Vector3.INF, "brzeg areny: wolne miejsce na ziemi (bez korzeni i pni)")


## Miejsce na brzegu areny (2 m za błotem) bez korzenia olbrzyma i pnia (farmer stoi tam na ziemi, nie na korzeniu:
## korzenie wchodzą do jeziora i bywają akurat od strony lądowiska). Pierwsze wolne od kierunku lądowiska na boki,
## co 10°; Vector3.INF, jeśli brak.
func _arena_bank(marsh: Node, terrain: MarshTerrain) -> Vector3:
	var a := terrain.arena
	var c := Vector2(a.x, a.y)
	var stumps: Array[Node3D] = (marsh.get_node("Level/Landmarks") as MarshLandmarks).stumps
	var toward := (terrain.pad_center - c).normalized()
	for k in 36:
		var ang := deg_to_rad(10.0) * ceilf(k / 2.0) * (1.0 if k % 2 == 1 else -1.0)  # 0, +10, -10, +20, ...
		var p := c + toward.rotated(ang) * (a.z + 2.0)
		if terrain.near_root(p.x, p.y, 2.0) or terrain.in_titan(p.x, p.y, 2.0) or terrain.mesh_height_at(p.x, p.y) < -0.4:
			continue
		if stumps.any(func(s: Node3D) -> bool: return Vector2(s.global_position.x - p.x, s.global_position.z - p.y).length() < 2.5):
			continue
		return Vector3(p.x, terrain.mesh_height_at(p.x, p.y), p.y)
	return Vector3.INF


static func _poly_dist(p: Vector2, pts: PackedVector2Array) -> float:
	var best := INF
	for i in pts.size() - 1:
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1]).distance_to(p))
	return best


## Olbrzymy: chodzenie po korzeniu i konarze, blizny nocą.
func _test_titans(marsh: Node, _terrain: MarshTerrain, player: Player) -> void:
	var titans := marsh.get_node("Level/Titans") as MarshTitans
	if titans.titans.is_empty():
		return
	# Chodzenie po korzeniu: farmer stoi na wierzchu, nad wodą, bez spowolnienia.
	var t0: Dictionary = titans.titans[0]
	var root: Dictionary = (t0["roots"] as Array).filter(func(r: Dictionary) -> bool: return r["kind"] == "spread")[0]
	var rp: PackedVector3Array = root["points"]
	var rr: PackedFloat32Array = root["radii"]
	var k := int(rp.size() * 0.5)
	player.global_position = rp[k] + Vector3(0, rr[k] + 1.2, 0)
	player.velocity = Vector3.ZERO
	await _frames(40)
	_check(player.is_on_floor() and player.global_position.y > rp[k].y + rr[k] * 0.6, "farmer stoi na korzeniu olbrzyma (%.1f m)" % player.global_position.y)
	_check(is_equal_approx(player.terrain_multiplier, 1.0), "na korzeniu bez spowolnienia")
	# Konar: farmer stoi na najniższym konarze wysoko nad bagnem.
	var top: Vector3 = (t0["limb_tops"] as Array)[0]
	player.global_position = top + Vector3(0, 1.0, 0)
	player.velocity = Vector3.ZERO
	await _frames(40)
	_check(player.is_on_floor() and player.global_position.y > 20.0, "farmer stoi na konarze olbrzyma (%.0f m nad wodą)" % player.global_position.y)
	# Noc: blizny świecą mocniej niż w dzień, światła przy pniach się zapalają.
	titans.set_night(1.0)
	var scar := MarshProps.material("TitanScar", "titan")
	var night_glow: float = scar.get_shader_parameter("strength_in")
	var lit := titans.lights.all(func(l: OmniLight3D) -> bool: return l.visible and l.light_energy > 1.0)
	titans.set_night(0.0)
	var day_glow: float = scar.get_shader_parameter("strength_in")
	_check(night_glow > day_glow * 4.0 and lit, "blizny świecą nocą (%.2f -> %.2f), światła przy pniach" % [day_glow, night_glow])


## Etap 1, krok 2: pijawki (łęgi w trzcinie, przyssanie, ubywanie Kondycji, odpadanie: sucho, dash, Boomshroom).
func _test_leeches(marsh: Node, terrain: MarshTerrain, player: Player) -> void:
	var swarm := marsh.get("leeches") as LeechSwarm
	var beds: Array = marsh.get("leech_beds")
	if swarm == null or beds.size() < 2:
		return
	# Farmer wchodzi do łęgu: pijawki płyną i się przysysają. Łęg bez czapli obok (dziobnięcie psuło pomiar Kondycji).
	var birds: Array = marsh.get("shoebills")
	var calm := beds.filter(func(b: LeechBed) -> bool:
		return birds.all(func(s: StiltShoebill) -> bool: return s.global_position.distance_to(b.center) > b.radius + StiltShoebill.STRIKE_RANGE + 3.0))
	var bed := (calm[0] if not calm.is_empty() else beds[0]) as LeechBed
	player.health = player.max_health
	player.global_position = terrain.floor_point(bed.center.x, bed.center.z) + Vector3(0, 0.3, 0)
	player.velocity = Vector3.ZERO
	var waited := 0
	while swarm.count() < 2 and waited < 600:
		await get_tree().physics_frame
		waited += 1
	_check(swarm.count() >= 2, "w łęgu pijawki przysysają się do nóg (%d po %.1f s)" % [swarm.count(), waited / 60.0])
	_check(GameState.knows(&"leech", "attach"), "przyssanie odkrywa wpis w bazie danych")
	var before := player.health
	var n := swarm.count()
	await _frames(60)
	var drained := before - player.health
	_check(drained > 0.5 * 0.6 * n and drained < 1.5 * 0.6 * swarm.count() + 0.1, "pijawki zabierają ok. 0,6 Kondycji/s każda (%.2f w 1 s przy %d)" % [drained, n])
	while swarm.attach():
		pass
	_check(swarm.count() == LeechSwarm.MAX, "najwyżej %d pijawek naraz" % LeechSwarm.MAX)
	# Dash: odpada jedna.
	player.dash_cooldown_left = 0.0
	player.dash(Vector3.RIGHT)
	await _frames(5)
	# (w łęgu na zwolnione miejsce zaraz przysysa się następna, więc liczy się zrzucenie, nie stan)
	_check(swarm.shaken["dash"] == 1 and swarm.count() >= LeechSwarm.MAX - 1, "dash zrzuca jedną pijawkę")
	# Sucho: po 3 s odpadają wszystkie, pijawki z łęgu nie wychodzą na ląd.
	# Najpierw koniec dashu: przeniesiony w trakcie farmer jechał dalej i z brzegu kępy wpadał z powrotem do wody.
	await _until(func() -> bool: return not player.is_dashing(), 60)
	# kępa wyraźnie nad wodą (0,3 m), nie sam brzeg
	var dry := terrain.random_spot(_fixed_rng(7), 0.3, 6.0, 14.0, false)
	if dry == Vector3.INF:
		dry = terrain.random_point(_fixed_rng(7))
	player.global_position = terrain.floor_point(dry.x, dry.z) + Vector3(0, 0.3, 0)
	player.velocity = Vector3.ZERO
	await _frames(90)
	_check(swarm.count() > 0, "po 1,5 s na suchym jeszcze wiszą")
	await _frames(120)
	_check(swarm.count() == 0 and swarm.shaken["dry"] >= 3, "po 3 s na suchym odpadają wszystkie")
	_check(GameState.knows(&"leech", "shake"), "zrzucenie odkrywa fakt w bazie danych")
	var on_land := 0
	for node in get_tree().get_nodes_in_group("leech"):
		var l := node as Leech
		if not l.dead and terrain.water_depth(l.global_position.x, l.global_position.z) <= 0.0:
			on_land += 1
	_check(on_land == 0, "pijawki nie wychodzą na ląd")
	# Boomshroom obok farmera w łęgu: przyssane odpadają, pijawki w wodzie w zasięgu giną.
	player.global_position = terrain.floor_point(bed.center.x, bed.center.z) + Vector3(0, 0.3, 0)
	player.velocity = Vector3.ZERO
	for i in 3:
		swarm.attach()
	var boom := BoomPlant.new()
	marsh.get_node("Level").add_child(boom)
	boom.global_position = player.global_position + Vector3(1.0, 0, 0)
	await _frames(100)
	_check(swarm.shaken["boom"] >= 3, "Boomshroom zrzuca przyssane pijawki")
	# Nietknięty łęg (farmer daleko, na suchym): Boomshroom w środku zabija pijawki w zasięgu.
	player.global_position = terrain.floor_point(dry.x, dry.z) + Vector3(0, 0.3, 0)
	var other := (beds[1] if bed != beds[1] else beds[0]) as LeechBed
	var near_before := other.leeches.filter(func(l: Leech) -> bool: return not l.dead and l.global_position.distance_to(other.center) < BoomPlant.RADIUS - 0.3).size()
	var boom2 := BoomPlant.new()
	marsh.get_node("Level").add_child(boom2)
	boom2.global_position = other.center
	await _frames(80)
	var near_after := other.leeches.filter(func(l) -> bool: return is_instance_valid(l) and not (l as Leech).dead and (l as Leech).global_position.distance_to(other.center) < BoomPlant.RADIUS - 0.3).size()
	_check(near_before == 0 or (near_after < near_before and GameState.knows(&"leech", "boom")), "Boomshroom zabija pijawki w wodzie (%d -> %d)" % [near_before, near_after])
	# Odporność (Waders, Honey Tea - krok 5): nie przysysają się.
	swarm.immune = true
	_check(not swarm.attach() and swarm.count() == 0, "z ochroną pijawki się nie przysysają")
	player.health = player.max_health


## Etap 1, krok 1: reżyser bagna (wynurzenia z wody), Razorwing, Puffer Frog, Toxin Gland.
func _test_creatures(marsh: Node, terrain: MarshTerrain, player: Player, rng: RandomNumberGenerator) -> void:
	var level := marsh.get_node("Level") as Node3D
	var director := marsh.get("director") as SpawnDirector
	_check(director != null and director.packs == SpawnDirector.MARSH_PACKS, "reżyser bagna z grupami bagna")
	if director == null:
		return
	director.enabled = false  # w teście grupy wypuszczane ręcznie
	var dry := terrain.random_spot(rng, 0.25, 2.0, 20.0, false)
	player.global_position = terrain.floor_point(dry.x, dry.z) + Vector3(0, 0.3, 0)
	player.velocity = Vector3.ZERO
	await _frames(10)
	var wet_ok := 0
	var land_ok := 0
	for i in 10:
		var w := director.find_spawn_point(SpawnDirector.MARSH_PACKS[0])
		if w != Vector3.INF and terrain.water_depth(w.x, w.z) > 0.15 and not terrain.in_arena(w.x, w.z):
			wet_ok += 1
		var l := director.find_spawn_point(SpawnDirector.MARSH_PACKS[1])
		if l != Vector3.INF and terrain.water_depth(l.x, l.z) <= 0.0:
			land_ok += 1
	_check(wet_ok >= 8, "Razorwingi wynurzają się z wody (%d/10)" % wet_ok)
	_check(land_ok >= 8, "Puffer Frogi wychodzą na suchych kępach (%d/10)" % land_ok)

	# Wynurzenie z wody: bąble i kręgi, po 1,5 s stado Razorwingów nad wodą.
	var water := terrain.random_spot(rng, -2.0, -0.3, 14.0, false)
	var source := director.spawn_pack("razorwing", 3, Vector3(water.x, 0.0, water.z))
	_check(source is WaterEmergence and absf(source.global_position.y - MarshTerrain.WATER_Y) < 0.05, "wynurzenie zaczyna się na tafli wody")
	await _frames(110)
	var wings := director.alive.filter(func(c: ForestCreature) -> bool: return c is Razorwing)
	_check(wings.size() == 3, "z wody wylatują 3 Razorwingi (%d)" % wings.size())
	var above := wings.all(func(c: Razorwing) -> bool: return c.global_position.y > MarshTerrain.WATER_Y + 0.4)
	_check(above, "Razorwingi latają nad wodą, nie pod nią")

	# Atak z boku: zawisa, rzuca się na wylot przez gracza i gryzie.
	var rw := wings[0] as Razorwing
	for c in wings.slice(1):
		(c as Razorwing).queue_free()
		director.alive.erase(c)
	var hp := player.health
	rw.global_position = player.global_position + Vector3(5.0, 1.2, 0.0)
	rw.state = Razorwing.State.WARN
	rw.set("_timer", 0.05)
	await _frames(60)
	_check(rw.darts >= 1 and player.health < hp, "Razorwing rzuca się na wylot i gryzie (%.0f -> %.0f)" % [hp, player.health])
	rw.take_hit(10.0)
	_check(not rw.dead and rw.state == Razorwing.State.RECOVER, "trafiony Razorwing odskakuje")
	rw.take_hit(10.0)
	_check(rw.dead, "dwa strzały zabijają Razorwinga (15 Kondycji)")
	await _frames(30)

	# Puffer Frog: skacze ku graczowi, z bliska nadyma się i pęka chmurą toksyny.
	var frog_at := player.global_position + Vector3(6.0, 0.0, 0.0)
	director.spawn_pack("puffer_frog", 1, Vector3(frog_at.x, director.call("_ground_at", frog_at.x, frog_at.z), frog_at.z))
	await _frames(100)
	var frogs := director.alive.filter(func(c: ForestCreature) -> bool: return c is PufferFrog)
	_check(frogs.size() == 1, "z kępy wychodzi Puffer Frog")
	if frogs.is_empty():
		return
	var frog := frogs[0] as PufferFrog
	var d0 := Vector2(frog.global_position.x - player.global_position.x, frog.global_position.z - player.global_position.z).length()
	var floor_ok := absf(frog.global_position.y - (marsh as Object).call("marsh_ground", frog.global_position.x, frog.global_position.z)) < 0.6
	_check(floor_ok, "żaba siedzi na kępie albo na tafli wody")
	var inflated := false
	for i in 480:
		await get_tree().physics_frame
		if frog.is_inflated():
			inflated = true
		if frog.clouds > 0:
			break
	var d1 := Vector2(frog.global_position.x - player.global_position.x, frog.global_position.z - player.global_position.z).length()
	_check(d1 < d0, "żaba skacze ku graczowi (%.1f -> %.1f m)" % [d0, d1])
	_check(inflated and frog.clouds == 1, "z bliska nadyma się i pęka chmurą")
	var clouds := level.get_children().filter(func(n: Node) -> bool: return n is ToxicCloud)
	_check(clouds.size() == 1, "chmura toksyny zostaje na miejscu")
	if not clouds.is_empty():
		var cloud := clouds[0] as ToxicCloud
		player.global_position = Vector3(cloud.global_position.x, player.global_position.y, cloud.global_position.z)
		player.velocity = Vector3.ZERO
		var before := player.health
		await _frames(60)
		_check(cloud.contains(player.global_position) and player.health < before - 2.0, "chmura zabiera Kondycję (%.1f)" % (before - player.health))
	# Trafiona w czasie nadymania pęka od razu.
	frog.state = PufferFrog.State.INFLATE
	frog.set("_timer", 1.0)
	frog.take_hit(5.0)
	_check(frog.clouds == 2 and frog.state == PufferFrog.State.REST, "trafiona podczas nadymania pęka od razu")
	frog.take_hit(30.0)
	_check(frog.dead, "żabę da się zabić z pistoletu")

	# Łup i baza danych.
	var gland := Pickup.entry_for(&"toxin_gland")
	_check(gland["scan"] == &"toxin_gland" and Pickup.SAMPLE_MODELS.has(&"toxin_gland"), "Toxin Gland: znajdźka z modelem")
	_check(ExpeditionInteraction.WATER_Y == MarshTerrain.WATER_Y and BogmawElder.TRAP_STUN == TrapPlant.BOSS_STUN, "stałe wspólnych skryptów zgodne z bagnem (poziom wody, ogłuszenie bossa)")
	_check(PlantCatalog.item_name(&"toxin_gland") == "Toxin Gland", "nazwa Toxin Gland")
	var drops := 0
	var probe := Razorwing.new()
	for i in 200:
		if not probe._drop_entry().is_empty():
			drops += 1
	probe.free()
	_check(drops > 50 and drops < 110, "stworzenia bagna zostawiają Toxin Gland z szansą 40%% (%d/200)" % drops)
	_check(Codex.is_marsh(&"razorwing") and Codex.is_marsh(&"puffer_frog") and Codex.is_marsh(&"toxin_gland"), "wpisy bagna w bazie danych")
	var r := GameState.research
	_check(GameState.knows(&"razorwing", "kill") and Codex.completion(r, 2, true, false) != Codex.completion(r, 2, true, true),
		"zabicie odkrywa fakt; kompletność liczy bagno dopiero po jego odkryciu")
	_check(not GameState.marsh_unlocked() and Codex.is_biome(&"razorwing"), "wpisy bagna nie liczą się do Meadow II")


## Etap 1, krok 3: Stilt Shoebill (dziobie wszystko w zasięgu, strzał płoszy) i Bog Basilisk (spojrzenie spowalnia).
func _test_shoebill_basilisk(marsh: Node, terrain: MarshTerrain, player: Player, rng: RandomNumberGenerator) -> void:
	var birds: Array = marsh.get("shoebills")
	if birds.is_empty():
		return
	var director := marsh.get("director") as SpawnDirector
	director.enabled = false
	var swarm := marsh.get("leeches") as LeechSwarm
	if swarm:
		swarm.immune = true
	var bird := birds[0] as StiltShoebill
	# Dziobnięcie: farmer podchodzi na 3 m.
	player.health = player.max_health
	var bp := bird.global_position
	player.global_position = terrain.floor_point(bp.x + 3.0, bp.z) + Vector3(0, 0.3, 0)
	player.velocity = Vector3.ZERO
	await _frames(70)
	_check(bird.strikes >= 1 and player.health <= player.max_health - StiltShoebill.STRIKE_DAMAGE + 0.5,
		"czapla dziobie, gdy się podejdzie (%.0f Kondycji)" % player.health)
	# Bije też stworzenia: żaba obok czapli (farmer daleko).
	player.global_position = terrain.floor_point(bp.x + 30.0, bp.z) + Vector3(0, 0.3, 0)
	await _frames(100)
	var frog := PufferFrog.new()
	frog.ground_height = func(x: float, z: float) -> float: return maxf(terrain.mesh_height_at(x, z), 0.0)
	marsh.get_node("Level").add_child(frog)
	frog.global_position = Vector3(bp.x + 2.0, 0.0, bp.z + 1.0)
	frog.set_physics_process(false)
	var before := bird.strikes
	await _frames(70)
	_check(bird.strikes > before and (frog.dead or frog.health < frog.max_health), "czapla bije też stworzenia")
	if is_instance_valid(frog):
		frog.queue_free()
	await _frames(100)
	# Strzał płoszy: odlatuje na inną płyciznę, nie ginie.
	var from := bird.global_position
	bird.take_hit(10.0)
	_check(bird.state == StiltShoebill.State.FLEE and GameState.knows(&"stilt_shoebill", "scare"), "strzał płoszy czaplę")
	await _frames(30)
	var wing := bird.find_child("WingL", true, false) as Node3D
	var lift_a := wing.rotation.z if wing else 0.0
	await _frames(7)
	_check(wing != null and wing.visible and absf(wing.rotation.z - lift_a) > 0.01, "w locie czapla rozkłada skrzydła i nimi macha")
	await _frames(123)
	_check(wing != null and not wing.visible, "po wylądowaniu skrzydła złożone")
	var moved := Vector2(bird.global_position.x - from.x, bird.global_position.z - from.z).length()
	var h := terrain.mesh_height_at(bird.global_position.x, bird.global_position.z)
	_check(moved > 20.0 and h < -0.1 and is_instance_valid(bird), "odlatuje %.0f m na inną płyciznę i stoi dalej" % moved)

	# Bog Basilisk: z wody od reżysera.
	_check(SpawnDirector.MARSH_PACKS.any(func(p: Dictionary) -> bool: return p["kind"] == "bog_basilisk"), "Bog Basilisk w grupach reżysera bagna")
	var water := terrain.random_spot(rng, -2.0, -0.3, 14.0, false)
	player.health = player.max_health
	player.global_position = terrain.floor_point(water.x + 14.0, water.z) + Vector3(0, 0.3, 0)
	player.velocity = Vector3.ZERO
	director.spawn_pack("bog_basilisk", 1, Vector3(water.x, 0.0, water.z))
	await _frames(110)
	var bas_list := director.alive.filter(func(c: ForestCreature) -> bool: return c is BogBasilisk)
	_check(bas_list.size() == 1, "z wody wybiega Bog Basilisk")
	if bas_list.is_empty():
		return
	var bas := bas_list[0] as BogBasilisk
	bas.set_physics_process(false)
	# Spojrzenie: kamera na bazyliszka -> spowolnienie; kamera w bok -> mija.
	# kierunek z czystym widokiem (losowa mapa: drzewo albo korzeń olbrzyma może zasłaniać)
	var clear_yaw := 0.0
	(player.get_node("CameraPivot/CameraPitch") as Node3D).rotation.x = deg_to_rad(-5.0)
	for k in 12:
		var yaw := TAU * k / 12.0
		(player.get_node("CameraPivot") as Node3D).rotation.y = yaw
		var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
		bas.global_position = player.global_position + fwd * 10.0
		bas.global_position.y = maxf(terrain.mesh_height_at(bas.global_position.x, bas.global_position.z), 0.0)
		await _frames(3)
		if bas.is_watched(player):
			clear_yaw = yaw
			break
	await _frames(2)
	bas.set_physics_process(true)
	await _frames(3)
	var watched := bas.gazing and is_equal_approx(player.slow_multiplier, BogBasilisk.GAZE_SLOW)
	_check(watched, "patrzenie bazyliszkowi w oczy spowalnia (x%.1f)" % player.slow_multiplier)
	bas.set_physics_process(false)
	(player.get_node("CameraPivot") as Node3D).rotation.y = clear_yaw + PI
	await _frames(20)
	bas.set_physics_process(true)
	await _frames(3)
	bas.set_physics_process(false)
	await _frames(15)
	_check(not bas.gazing and is_equal_approx(player.slow_multiplier, 1.0), "odwrócenie wzroku zdejmuje spowolnienie")
	_check(GameState.knows(&"bog_basilisk", "gaze"), "spojrzenie odkrywa fakt w bazie danych")
	# Ugryzienie z bliska.
	player.health = player.max_health
	bas.global_position = player.global_position + Vector3(1.5, 0, 0)
	bas.set_physics_process(true)
	await _frames(70)
	_check(bas.bites >= 1 and player.health <= player.max_health - BogBasilisk.BITE_DAMAGE + 0.5, "bazyliszek gryzie z bliska (%.0f)" % player.health)
	bas.take_hit(40.0)
	_check(not bas.dead, "90 Kondycji: dwa strzały po 40 nie wystarczą")
	bas.take_hit(40.0)
	bas.take_hit(40.0)
	_check(bas.dead, "bazyliszka da się zabić")
	player.health = player.max_health


## Etap 1, krok 4: Głębiny (tęczowe kożuchy z Bog Iron, przytrzymane E; zatopiona skrzynia z reliktem).
func _test_deep(marsh: Node, terrain: MarshTerrain, player: Player) -> void:
	var spots: Array = marsh.get("deep_spots")
	var films := spots.filter(func(s: DeepSpot) -> bool: return s.kind == "iron")
	var crates := spots.filter(func(s: DeepSpot) -> bool: return s.kind == "crate")
	if films.is_empty():
		return
	var interaction := player.get_node("Interaction") as ExpeditionInteraction
	var swarm := marsh.get("leeches") as LeechSwarm
	if swarm:
		swarm.immune = true
	var film := films[0] as DeepSpot
	var run := GameState.run
	var iron_before := run.count(&"bog_iron")
	player.global_position = terrain.floor_point(film.global_position.x, film.global_position.z) + Vector3(0, 0.3, 0)
	player.velocity = Vector3.ZERO
	await _frames(10)
	_check(interaction.get("_last_prompt").begins_with("[Hold E] Bog Iron"), "w kożuchu podpowiedź [Hold E] Bog Iron")
	# Puszczone za wcześnie: postęp opada.
	Input.action_press("interact")
	await _frames(60)
	Input.action_release("interact")
	var half := film.progress
	await _frames(30)
	_check(half > 0.8 and film.progress < half - 0.5 and not film.used, "puszczone E: postęp opada (%.1f -> %.1f s)" % [half, film.progress])
	# Przytrzymane 2 s: Bog Iron w plecaku, kożuch wybrany.
	Input.action_press("interact")
	await _frames(140)
	Input.action_release("interact")
	_check(film.used and run.count(&"bog_iron") > iron_before, "przytrzymane E przez 2 s daje Bog Iron (%d)" % run.count(&"bog_iron"))
	_check(GameState.knows(&"bog_iron", "pickup"), "wydobycie odkrywa fakt w bazie danych")
	_check(not film.contains(player.global_position), "wybrany kożuch nie daje więcej")
	var entry := Pickup.entry_for(&"bog_iron")
	_check(Pickup.SAMPLE_MODELS.has(&"bog_iron") and entry["scan"] == &"bog_iron" and PlantCatalog.item_name(&"bog_iron") == "Bog Iron", "Bog Iron: znajdźka z modelem i nazwą")
	# Skrzynia: 3 s, potem relikt na wodzie.
	if not crates.is_empty():
		var crate := crates[0] as DeepSpot
		var level := marsh.get_node("Level")
		var relics_before := level.get_children().filter(func(n: Node) -> bool: return n is Pickup and (n as Pickup).kind == "artifact").size()
		player.global_position = terrain.floor_point(crate.global_position.x, crate.global_position.z) + Vector3(0, 0.3, 0)
		player.velocity = Vector3.ZERO
		await _frames(5)
		Input.action_press("interact")
		await _frames(200)
		Input.action_release("interact")
		var relics := level.get_children().filter(func(n: Node) -> bool: return n is Pickup and (n as Pickup).kind == "artifact")
		_check(crate.used and relics.size() == relics_before + 1, "otwarta skrzynia wypuszcza relikt")
		if relics.size() > relics_before:
			var relic := relics[-1] as Pickup
			_check(absf(relic.global_position.y - MarshTerrain.WATER_Y) < 0.2, "relikt leży na wodzie")


## Etap 1, krok 5: projekt Waders przed dziuplą olbrzyma, Waders z warsztatu (płycizna bez spowolnienia, pijawki
## się nie przysysają) i Honey Tea z kuchni (przyssane pijawki odpadają same po 2 s).
func _test_waders_tea(marsh: Node, terrain: MarshTerrain, player: Player) -> void:
	var level := marsh.get_node("Level")
	var plans := level.get_children().filter(func(n: Node) -> bool: return n is Pickup and (n as Pickup).kind == "plan")
	if plans.is_empty():
		_check(false, "projekt Waders na bagnie")
		return
	var plan := plans[0] as Pickup
	# Podniesienie uczy projektu (leży na najwyższej hubie: _check_spots_layout).
	var interaction := player.get_node("Interaction") as ExpeditionInteraction
	player.global_position = plan.global_position + Vector3(0, 0.2, 0)
	player.velocity = Vector3.ZERO
	await _frames(5)
	interaction.set("_target", {"collider": plan, "position": plan.global_position})
	interaction.call("_interact")
	await _frames(2)
	_check(GameState.has_upgrade(&"plan_waders") and not is_instance_valid(plan) or plan.is_queued_for_deletion(), "E na projekcie uczy przepisu na Waders")
	# Warsztat: bez surowców brak, z surowcami jest.
	var recipe := Recipes.get_recipe(&"waders")
	_check(not recipe.is_empty() and Recipes.problem(recipe).begins_with("Missing"), "Waders w warsztacie: brakuje surowców")
	GameState.add_resource(&"toxin_gland", 2)
	GameState.add_resource(&"bog_iron", 3)
	_check(Recipes.craft(&"waders") and GameState.has_upgrade(&"waders"), "Waders z 2 Toxin Gland + 3 Bog Iron")
	_check(GameState.knows(&"bog_iron", "craft") and GameState.knows(&"toxin_gland", "craft"), "użycie w warsztacie odkrywa fakty")
	# Na wyprawie: płycizna bez spowolnienia, pijawki się nie przysysają (bez Waders: dla porównania wyżej w teście).
	var swarm := marsh.get("leeches") as LeechSwarm
	swarm.immune = GameState.has_upgrade(&"waders")
	var shallow := terrain.random_spot(_fixed_rng(8), -0.45, -0.3, 14.0, false)
	player.global_position = terrain.floor_point(shallow.x, shallow.z) + Vector3(0, 0.5, 0)
	player.velocity = Vector3.ZERO
	await _frames(25)
	_check(is_equal_approx(player.terrain_multiplier, 1.0), "w Waders płycizna nie spowalnia (x%.2f)" % player.terrain_multiplier)
	_check(not swarm.attach(), "w Waders pijawki się nie przysysają")
	player.set_waders(true)
	var rubber := 0
	for node in (player.get_node("Visual") as Node3D).find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var o := mi.get_active_material(i) as BaseMaterial3D
			if o and o.albedo_color.is_equal_approx(Player.WADERS_BIB):
				rubber += 1
	_check(rubber > 0, "Waders widać na farmerze (gumowy kombinezon i buty)")
	# Honey Tea: danie w kuchni, przyssane pijawki odpadają same po 2 s.
	var tea := Meals.get_meal(&"honey_tea")
	_check(not tea.is_empty() and tea["cost"].has(&"honey"), "Honey Tea w kuchni (z miodu)")
	swarm.immune = false
	swarm.self_detach = 2.0
	var bed := (marsh.get("leech_beds") as Array)[0] as LeechBed
	player.global_position = terrain.floor_point(bed.center.x, bed.center.z) + Vector3(0, 0.3, 0)
	swarm.attach()
	var before := int(swarm.shaken["tea"])
	await _frames(150)
	_check(int(swarm.shaken["tea"]) > before, "po Honey Tea pijawki odpadają same po 2 s")
	swarm.self_detach = 0.0
	swarm.immune = true


## Etap 1, krok 6: Bonepicker na Kościanym Kurhanie (gniazdo, cień przed nurkowaniem, kradzież, upuszczanie łupu,
## faza na ziemi z biciem skrzydłami i rzutem kością, osłona za przeszkodą), nagrody i gniazdo oddające łupy.
func _test_bonepicker(marsh: Node, terrain: MarshTerrain, player: Player) -> void:
	var bird := marsh.get("bonepicker") as Bonepicker
	var nest := marsh.get("nest") as BoneNest
	if bird == null or nest == null:
		_check(false, "Bonepicker i gniazdo na kurhanie")
		return
	var level := marsh.get_node("Level")
	var hud := marsh.get_node("HUD")
	var director := marsh.get("director") as SpawnDirector
	var swarm := marsh.get("leeches") as LeechSwarm
	if swarm:
		swarm.immune = true
	var np := nest.global_position
	var landmarks := level.get_node("Landmarks") as MarshLandmarks
	_check(bird.global_position.distance_to(nest.seat()) < 0.3 and bird.state == Bonepicker.State.PERCH, "sęp siedzi w gnieździe")
	_check(not bird.awake(), "sęp śpi, dopóki nikt nie wejdzie na kurhan")
	# Wejście na kurhan budzi sępa; walka wstrzymuje reżysera i pokazuje pasek życia.
	bird.process_mode = Node.PROCESS_MODE_INHERIT
	var top := terrain.barrow_point()
	var dir := Vector3(np.x - top.x, 0, np.z - top.z).normalized()
	var stand := top + dir * 3.0
	stand.y = terrain.mesh_height_at(stand.x, stand.z) + 0.2
	player.global_position = stand
	player.velocity = Vector3.ZERO
	await _frames(20)
	_check(bird.awake(), "wejście na kurhan budzi Bonepickera")
	_check(director.boss_pause and hud.call("boss_visible"), "w walce reżyser czeka, widać pasek życia")
	_check(GameState.run.fight_level == GameState.run.danger_level(), "początek walki ustala poziom Danger dla Bonepickera")
	await _frames(100)
	_check(bird.global_position.y > top.y + 5.0, "sęp krąży wysoko nad kurhanem (%.1f m nad szczytem)" % (bird.global_position.y - top.y))
	var run := GameState.run
	run.add_item(&"bog_iron", 2)
	run.add_item(&"toxin_gland", 1)
	# Unik: cień idzie za graczem, staje na ostatnie 0,65 s; kto z niego wyjdzie, nie dostaje.
	player.health = player.max_health
	var items_before := run.used_space()
	bird.begin_mark()
	await _frames(10)
	_check(bird.shadow_visible(), "przed nurkowaniem pod graczem rośnie cień")
	await _until(func() -> bool: return bird.state == Bonepicker.State.DIVE, 200)
	var locked := player.global_position
	player.global_position = locked + Vector3(dir.z, 0, -dir.x) * 4.0
	player.global_position.y = terrain.mesh_height_at(player.global_position.x, player.global_position.z) + 0.2
	player.velocity = Vector3.ZERO
	await _until(func() -> bool: return bird.state != Bonepicker.State.DIVE, 120)
	_check(bird.dives == 1 and bird.steals == 0 and run.used_space() == items_before and player.health > player.max_health - Bonepicker.DIVE_DAMAGE + 0.5, "wyjście z cienia przed uderzeniem = unik")
	# Trafienie: 12 obrażeń i kradzież 1 przedmiotu z plecaka; sęp leci z łupem do gniazda.
	player.global_position = stand
	player.velocity = Vector3.ZERO
	await _frames(5)
	bird.begin_mark()
	await _until(func() -> bool: return bird.state == Bonepicker.State.CARRY or bird.dives >= 2, 240)
	_check(bird.steals == 1 and run.used_space() == items_before - 1 and bird.carrying(), "nurkowanie kradnie przedmiot z plecaka")
	_check(player.health <= player.max_health - Bonepicker.DIVE_DAMAGE + 0.5, "uderzenie zadaje obrażenia (%.0f)" % (player.max_health - player.health))
	_check(GameState.knows(&"bonepicker", "steal"), "kradzież odkrywa fakt w bazie danych")
	# Trafiony z łupem upuszcza go.
	var loose_before := level.get_children().filter(func(n: Node) -> bool: return n is Pickup and (n as Pickup).dropped).size()
	bird.take_hit(5.0, player.global_position)
	await _frames(130)
	var loose := level.get_children().filter(func(n: Node) -> bool: return n is Pickup and (n as Pickup).dropped)
	_check(bird.drops == 1 and not bird.carrying() and loose.size() == loose_before + 1, "trafiony z łupem upuszcza go na ziemię")
	if loose.size() > loose_before:
		var drop := loose[-1] as Pickup
		var gy := maxf(terrain.mesh_height_at(drop.global_position.x, drop.global_position.z), MarshTerrain.WATER_Y)
		_check(absf(drop.global_position.y - gy) < 0.3, "upuszczony przedmiot spada na ziemię")
	# Niedogoniony łup ląduje w gnieździe.
	await _until(func() -> bool: return bird.state == Bonepicker.State.CIRCLE, 200)
	player.global_position = stand
	player.velocity = Vector3.ZERO
	bird.begin_mark()
	await _until(func() -> bool: return bird.state == Bonepicker.State.CARRY or bird.dives >= 4, 240)
	await _until(func() -> bool: return bird.state != Bonepicker.State.CARRY, 900)
	_check(bird.stashes == 1 and nest.stored.size() == 1, "niedogoniony łup ląduje w gnieździe (%d)" % nest.stored.size())
	# Faza 2: poniżej połowy życia ląduje przy graczu i walczy pieszo.
	player.global_position = stand
	player.velocity = Vector3.ZERO
	bird.take_hit(bird.health - bird.max_health * 0.45, player.global_position)
	_check(bird.phase == 2, "poniżej połowy życia faza 2")
	await _until(func() -> bool: return bird.state == Bonepicker.State.GROUND, 400)
	await _frames(20)
	var flat := Vector2(bird.global_position.x - player.global_position.x, bird.global_position.z - player.global_position.z).length()
	_check(bird.state != Bonepicker.State.LAND and bird.is_on_floor() and flat < 12.0, "sęp ląduje przy graczu (%.1f m)" % flat)
	# Bicie skrzydłami z bliska: obrażenia i odrzut.
	var near := bird.global_position + Vector3(bird.global_basis.z.x, 0, bird.global_basis.z.z).normalized() * 2.5
	near.y = terrain.mesh_height_at(near.x, near.z) + 0.1
	player.global_position = near
	player.velocity = Vector3.ZERO
	player.health = player.max_health
	var gusts_before := bird.gusts
	bird.begin_gust()
	await _until(func() -> bool: return bird.gusts > gusts_before, 120)
	await _frames(10)
	var pushed := Vector2(player.global_position.x - bird.global_position.x, player.global_position.z - bird.global_position.z).length()
	_check(bird.gusts > gusts_before and player.health <= player.max_health - Bonepicker.GUST_DAMAGE + 0.5 and pushed > 3.0, "bicie skrzydłami rani i odrzuca (%.1f m)" % pushed)
	# Rzut kością: trafia gracza na otwartym terenie, przeszkoda (np. żebro) ją zatrzymuje.
	bird.process_mode = Node.PROCESS_MODE_DISABLED
	player.global_position = stand
	player.velocity = Vector3.ZERO
	await _frames(5)
	await _until(func() -> bool: return player.is_on_floor(), 120)
	await _frames(5)
	player.health = player.max_health
	var hits_before := bird.bone_hits
	var from := player.global_position + Vector3(2.5, 9, 0)  # stromo z góry: stok kurhanu nie przetnie łuku
	var bone := BoneThrow.new()
	bone.owner_boss = bird
	level.add_child(bone)
	bone.launch(from, player.global_position + Vector3(0, 0.9, 0), 1.0)
	await _frames(90)
	_check(bird.bone_hits == hits_before + 1 and player.health <= player.max_health - Bonepicker.BONE_DAMAGE + 0.5, "kość rzucona po łuku trafia gracza")
	var wall := StaticBody3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.6, 12.0, 4.0)
	var wall_col := CollisionShape3D.new()
	wall_col.shape = box
	wall.add_child(wall_col)
	level.add_child(wall)
	wall.global_position = player.global_position + Vector3(1.3, 2.0, 0)
	await _frames(2)
	player.health = player.max_health
	var blocked_before := bird.bones_blocked
	var bone2 := BoneThrow.new()
	bone2.owner_boss = bird
	level.add_child(bone2)
	bone2.launch(from, player.global_position + Vector3(0, 0.9, 0), 1.0)
	await _frames(90)
	_check(bird.bones_blocked == blocked_before + 1 and is_equal_approx(player.health, player.max_health), "przeszkoda zatrzymuje kość (osłona)")
	wall.queue_free()
	var rib_body := landmarks.find_children("*", "StaticBody3D", true, false)
	_check(not rib_body.is_empty() and ((rib_body[0] as StaticBody3D).collision_layer & 1) != 0, "żebra olbrzyma zatrzymują kości (warstwa świata)")
	bird.process_mode = Node.PROCESS_MODE_INHERIT
	# Pokonany: nagrody pod sępem, gniazdo oddaje łupy i znajdźki.
	var bird_at := bird.global_position
	bird.take_hit(1000.0, player.global_position)
	await _frames(5)
	var rewards := level.get_children().filter(func(n: Node) -> bool: return n is Pickup and Vector2(n.global_position.x - bird_at.x, n.global_position.z - bird_at.z).length() < 3.0)
	var seeds := rewards.filter(func(p: Pickup) -> bool: return p.item_id == &"seed_honeybell" and p.amount == Bonepicker.SEEDS)
	var bones := rewards.filter(func(p: Pickup) -> bool: return p.item_id == &"old_bones" and p.amount == Bonepicker.BONES)
	var plan := rewards.filter(func(p: Pickup) -> bool: return p.kind == "plan" and p.plan_id == &"plan_bone_meal")
	_check(seeds.size() == 1 and bones.size() == 1 and plan.size() == 1, "nagroda: 3 nasiona Honeybell, 4 Old Bones, projekt Bone Meal")
	var spilled := level.get_children().filter(func(n: Node) -> bool: return n is Pickup and n.global_position.distance_to(np) < 3.0)
	_check(nest.spilled and nest.stored.is_empty() and spilled.size() >= 1 + MARSH_SCRIPT.NEST_LOOT.x, "gniazdo oddaje skradzione rzeczy i znajdźki (%d)" % spilled.size())
	_check(GameState.knows(&"bonepicker", "kill") and GameState.knows(&"bonepicker", "drop"), "pokonanie i upuszczenie łupu odkrywają fakty")
	await _frames(70)
	_check(not director.boss_pause and not hud.call("boss_visible"), "po walce reżyser wraca, pasek życia znika")
	_check(GameState.run.fight_level == -1, "po walce liczy się bieżący poziom Danger")
	_check(Pickup.SAMPLE_MODELS.has(&"old_bones") and PlantCatalog.item_name(&"old_bones") == "Old Bones", "Old Bones: znajdźka z modelem i nazwą")


## Etap 1, krok 7: Bogmaw Elder w arenie (faza 1: bąble i ugryzienie, unik, oczy ×2, chwyt i wyrwanie się dashami, ryk;
## faza 2: grzęzawisko ×0,5, kępy toną po 6 s, wybrzuszenie pod graczem, Snapper łapie przy wyskoku), nagrody,
## etap 2 bagna i latarnia przy arenie. Marsh Map u Sporekinów otwiera bagno.
func _test_bogmaw(marsh: Node, terrain: MarshTerrain, player: Player) -> void:
	var boss := marsh.get("bogmaw") as BogmawElder
	if boss == null:
		_check(false, "Bogmaw Elder w arenie")
		return
	var level := marsh.get_node("Level")
	var hud := marsh.get_node("HUD")
	var director := marsh.get("director") as SpawnDirector
	var swarm := marsh.get("leeches") as LeechSwarm
	if swarm:
		swarm.immune = true
	var c := boss.arena_center
	_check(not boss.awake() and Vector2(boss.global_position.x - c.x, boss.global_position.z - c.z).length() < 0.5, "Bogmaw śpi na środku błotnego jeziora")
	_check(boss.global_position.y + 2.45 > BogmawElder.MUD_Y, "nad błotem świecą tylko jego oczy")
	boss.process_mode = Node.PROCESS_MODE_INHERIT
	# Wejście na brzeg areny budzi bossa. Brzeg od strony lądowiska, ale nie na korzeniu olbrzyma ani na pniu
	# (stamtąd fala ryku i ugryzienia nie sięgają).
	var bank := _arena_bank(marsh, terrain)
	if bank == Vector3.INF:
		bank = c + (Vector3(terrain.pad_center.x, 0, terrain.pad_center.y) - Vector3(c.x, 0, c.z)).normalized() * (boss.arena_radius + 2.0)
	var dir := Vector3(bank.x - c.x, 0, bank.z - c.z).normalized()
	bank.y = terrain.mesh_height_at(bank.x, bank.z) + 0.3
	player.global_position = bank
	player.velocity = Vector3.ZERO
	player.health = player.max_health
	await _frames(20)
	_check(boss.awake(), "wejście na arenę budzi Bogmaw Eldera")
	_check(director.boss_pause and hud.call("boss_visible"), "w walce reżyser czeka, widać pasek życia bossa")
	# Unik: z kręgu bąbli trzeba uciec, zanim wyskoczy.
	boss.grab_chance = 0.0
	await _until(func() -> bool: return boss.is_marking(), 400)
	var mark := boss.marker_point()
	_check(boss.is_marking() and Vector2(mark.x - player.global_position.x, mark.z - player.global_position.z).length() < 0.6, "pod graczem na błocie rośnie krąg bąbli")
	var away := bank + dir * 6.0
	away.y = terrain.mesh_height_at(away.x, away.z) + 0.3
	player.global_position = away
	player.velocity = Vector3.ZERO
	await _until(func() -> bool: return boss.leaps >= 1 and boss.state != BogmawElder.State.LEAP, 200)
	_check(boss.leaps == 1 and boss.bites == 0 and is_equal_approx(player.health, player.max_health), "kto ucieknie z kręgu bąbli, nie dostaje")
	# Oczy nad błotem: słaby punkt, ×2 obrażeń.
	await _until(func() -> bool: return boss.state == BogmawElder.State.EYES, 200)
	var hp := boss.health
	boss.take_hit(10.0, player.global_position)
	_check(boss.state == BogmawElder.State.EYES and is_equal_approx(hp - boss.health, 20.0), "trafienie w wynurzone oczy: ×2 obrażeń (%.0f)" % (hp - boss.health))
	_check(GameState.knows(&"bogmaw_elder", "eyes"), "słaby punkt odkrywa fakt w bazie danych")
	# Ugryzienie: kto stoi w kręgu, dostaje 22.
	player.global_position = bank
	player.velocity = Vector3.ZERO
	player.health = player.max_health
	await _until(func() -> bool: return boss.bites >= 1, 600)
	_check(boss.bites == 1 and player.health <= player.max_health - BogmawElder.BITE_DAMAGE + 0.5, "wyskok z błota gryzie (%.0f)" % (player.max_health - player.health))
	# Chwyt: gracz w paszczy, traci zdrowie; trzy dashe uwalniają.
	await _until(func() -> bool: return boss.state == BogmawElder.State.EYES or boss.state == BogmawElder.State.ROAR, 300)
	boss.grab_chance = 1.0
	player.global_position = bank
	player.velocity = Vector3.ZERO
	player.health = player.max_health
	await _until(func() -> bool: return boss.grabbing(), 900)
	_check(boss.grabbing() and boss.grabs == 1, "czasem chwyta i ciągnie do jeziora")
	_check(GameState.knows(&"bogmaw_elder", "grab"), "chwyt odkrywa fakt w bazie danych")
	await _frames(30)
	var held := player.global_position.distance_to(boss.mouth_point())
	_check(held < 1.0 and player.health < player.max_health - BogmawElder.BITE_DAMAGE, "chwycony gracz wisi w paszczy i traci zdrowie")
	for i in BogmawElder.GRAB_DASHES:
		boss.struggle()
		await _frames(5)
	await _frames(5)
	_check(not boss.grabbing() and boss.escapes == 1, "trzy dashe wyrywają z paszczy")
	boss.grab_chance = 0.0
	# Ryk: fala po arenie, kto stoi na ziemi, obrywa (trzeba przeskoczyć).
	player.global_position = bank
	player.velocity = Vector3.ZERO
	# Najpierw farmer musi stać: gdy po wyrwaniu się boss od razu ryczy, fala startuje ok. 1 m od gracza
	# i mija go w ok. 6 klatek, a farmer po przeniesieniu spada 4-5 klatek (stąd co któryś przebieg pudło).
	await _until(func() -> bool: return player.is_on_floor(), 60)
	await _frames(2)
	player.health = player.max_health
	var hits := boss.roar_hits
	boss.call("_roar")
	await _until(func() -> bool: return boss.roar_hits > hits, 300)
	_check(boss.roars >= 1 and boss.roar_hits == hits + 1 and player.health <= player.max_health - BogmawElder.ROAR_DAMAGE + 0.5, "ryk: fala po arenie rani stojących na ziemi")
	# Faza 2: grzęzawisko. Trafienie w wynurzone oczy liczy się ×2 (bez tego boss ginął od razu, bez fazy 2).
	var to_half := boss.health - boss.max_health * 0.45
	if boss.state == BogmawElder.State.EYES:
		to_half /= BogmawElder.EYE_BONUS
	boss.take_hit(to_half, player.global_position)
	_check(boss.phase == 2 and boss.mire, "poniżej połowy życia: faza 2, arena w grzęzawisko")
	await _frames(10)
	_check(boss.islands.size() == BogmawElder.ISLANDS, "w grzęzawisku wynurzają się kępy-wysepki (%d)" % boss.islands.size())
	# Kępy wynurzają się losowo, także na brzegu: ta pod farmerem zdjęłaby spowolnienie (po drugiej stronie jeziora).
	for k in boss.islands.size():
		var i_k := boss.islands[k]
		if Vector2(i_k.global_position.x - bank.x, i_k.global_position.z - bank.z).length() < MudIsland.RADIUS + 2.0:
			i_k.global_position = Vector3(c.x, BogmawElder.MUD_Y, c.z) - dir * (4.0 + 3.0 * k)
	player.global_position = bank
	player.velocity = Vector3.ZERO
	await _frames(20)
	_check(player.terrain_multiplier <= MARSH_SCRIPT.MIRE_SPEED + 0.01, "w grzęzawisku gracz brnie ×0,5 (x%.2f)" % player.terrain_multiplier)
	var isl := boss.islands[0]
	isl.global_position = c + dir * 6.0  # znane miejsce na jeziorze (losowe bywa pod korzeniem albo na stoku)
	await _frames(2)
	player.global_position = isl.global_position + Vector3(0, MudIsland.HEIGHT + 0.3, 0)
	player.velocity = Vector3.ZERO
	await _frames(20)
	_check(isl.supports(player.global_position) and player.terrain_multiplier > MARSH_SCRIPT.MIRE_SPEED + 0.1, "na kępie bez spowolnienia (x%.2f)" % player.terrain_multiplier)
	_check(not boss.is_marking() or boss.marker_point().distance_to(player.global_position) > 2.0, "na kępę nie wyskakuje")
	await _frames(int(MudIsland.LIFE * 60) + 30)
	_check(isl.sinking, "kępa tonie po 6 s stania")
	# Wybrzuszenie pod graczem i Snapper: łapie go przy wyskoku.
	player.global_position = bank
	player.velocity = Vector3.ZERO
	await _frames(5)
	var snap := TrapPlant.new()
	level.add_child(snap)
	snap.global_position = Vector3(bank.x, bank.y - 0.3, bank.z) + Vector3(dir.z, 0, -dir.x) * 0.8
	await _frames(100)
	await _until(func() -> bool: return boss.is_marking(), 600)
	var bulge := boss.marker_point()
	_check(boss.bulges >= 1 and Vector2(bulge.x - player.global_position.x, bulge.z - player.global_position.z).length() < 0.6, "pod graczem wybrzusza się błoto")
	await _until(func() -> bool: return boss.state == BogmawElder.State.TRAPPED, 200)
	_check(boss.trapped == 1 and boss.state == BogmawElder.State.TRAPPED and boss.collision_layer != 0, "Snapper łapie go przy wyskoku (ogłuszony nad błotem)")
	_check(GameState.knows(&"bogmaw_elder", "snapper"), "złapanie Snapperem odkrywa fakt w bazie danych")
	# Pokonany: nagrody na brzegu, etap 2 bagna, latarnia ląduje przy arenie.
	var beacon := level.get_node("EvacBeacon") as Node3D
	boss.take_hit(5000.0, player.global_position)
	await _frames(5)
	var rewards := level.get_children().filter(func(n: Node) -> bool: return n is Pickup and Vector2(n.global_position.x - c.x, n.global_position.z - c.z).length() < boss.arena_radius + 6.0)
	var rice := rewards.filter(func(p: Pickup) -> bool: return p.item_id == &"rice" and p.amount == 4)
	var tooth := rewards.filter(func(p: Pickup) -> bool: return p.item_id == &"bogmaw_tooth")
	var plan := rewards.filter(func(p: Pickup) -> bool: return p.kind == "plan" and p.plan_id == &"plan_rice_paddy")
	_check(rice.size() == 1 and tooth.size() == 1 and plan.size() == 1, "nagroda: ryż ×4, Bogmaw Tooth, projekt Rice Paddy")
	_check(GameState.has_upgrade(&"marsh_stage2") and marsh.get("boss_defeated"), "pokonanie odblokowuje etap 2 bagna")
	_check(GameState.knows(&"bogmaw_elder", "kill") and GameState.knows(&"bogmaw_elder", "bite"), "pokonanie i ugryzienie odkrywają fakty")
	await _frames(230)
	var bd := Vector2(beacon.global_position.x - c.x, beacon.global_position.z - c.z).length()
	_check(bd < boss.arena_radius + 12.0, "latarnia ląduje przy arenie (%.0f m od środka)" % bd)
	_check(not boss.mire and not director.boss_pause and not hud.call("boss_visible"), "po walce: koniec grzęzawiska, reżyser wraca, pasek znika")
	var surf := float(marsh.call("surface_y", Vector3(c.x, -1.2, c.z)))
	_check(is_equal_approx(surf, BogmawElder.MUD_Y), "rzucone nasiono pływa na błocie areny")
	# Marsh Map: handlarz Sporekinów sprzedaje ją po pokonaniu Puffkinga; kupienie otwiera bagno.
	var offer := Trades.get_offer(&"marsh_access")
	var run := GameState.run
	run.add_item(&"mycelium_fiber", 3)
	run.add_item(&"glow_spores", 2)
	GameState.upgrades.erase(&"forest_stage2")
	GameState.upgrades.erase(&"marsh_access")
	_check(not offer.is_empty() and Trades.problem(offer, run) == "After the Puffking", "Marsh Map dopiero po Puffkingu")
	GameState.add_upgrade(&"forest_stage2")
	_check(Trades.buy(&"marsh_access", run) and GameState.marsh_unlocked(), "kupiona Marsh Map otwiera Bagna Mgieł")
	_check(PlantCatalog.item_name(&"bogmaw_tooth") == "Bogmaw Tooth" and Pickup.SAMPLE_MODELS.has(&"rice"), "Bogmaw Tooth i ryż: znajdźki z modelem i nazwą")


## Etap 1 w całości: wpisy w bazie danych z planu, zasady, przeciwnicy, bossowie i nagrody są na mapie.
func _test_stage_complete(marsh: Node) -> void:
	var planned := [&"leech", &"razorwing", &"puffer_frog", &"stilt_shoebill", &"bog_basilisk", &"bonepicker", &"bogmaw_elder",
		&"bog_iron", &"honeybell", &"waders", &"mire_titan", &"toxin_gland", &"old_bones", &"bone_meal", &"rice", &"bogmaw_tooth"]
	var missing := planned.filter(func(id: StringName) -> bool: return not Codex.is_marsh(id))
	_check(missing.is_empty(), "baza danych: wszystkie wpisy etapu 1 bagna (%d) %s" % [planned.size(), missing])
	var known := {}
	for id: StringName in Codex.ENTRIES:
		if not Codex.is_marsh(id):
			known[id] = (Codex.ENTRIES[id]["facts"] as Array).map(func(f: Dictionary) -> String: return f["how"])
	_check(Codex.completion(known, 2, true, false) == 100 and Codex.completion(known, 2, true, true) < 100, "wpisy bagna liczą się do kompletności dopiero po odkryciu bagna")
	var parts := ["leeches", "director", "titans", "shoebills", "deep_spots", "nest"]
	var absent := parts.filter(func(n: String) -> bool:
		var v: Variant = marsh.get(n)
		return v == null or (v is Array and (v as Array).is_empty()))
	_check(absent.is_empty(), "na mapie: pijawki, reżyser, olbrzymy, czaple, głębiny, gniazdo Bonepickera %s" % [absent])
	var recipes := [&"waders", &"bone_meal", &"rice_paddy"].filter(func(id: StringName) -> bool: return Recipes.get_recipe(id).is_empty())
	var meals := [&"honey_tea", &"rice_bowl"].filter(func(id: StringName) -> bool: return Meals.get_meal(id).is_empty())
	_check(recipes.is_empty() and meals.is_empty() and PlantCatalog.get_plant(&"honeybell") != null, "nagrody w bazie: Waders, Bone Meal, Rice Paddy, Honey Tea, Rice Bowl, Honeybell")


## Czeka na warunek (najwyżej `limit` klatek fizyki).
func _until(cond: Callable, limit: int) -> void:
	for i in limit:
		if cond.call():
			return
		await get_tree().physics_frame


## Ile pierwszych punktów krzywej leży dalej niż `tail` m (wzdłuż krzywej) od jej końca.
static func _without_tail(pts: PackedVector3Array, tail: float) -> int:
	var acc := 0.0
	var i := pts.size() - 1
	while i > 0 and acc < tail:
		acc += pts[i].distance_to(pts[i - 1])
		i -= 1
	return i + 1


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok   ", label)
	else:
		_failures += 1
		printerr("  FAIL ", label)


## RNG ze stałym ziarnem (RandomNumberGenerator.new() bez ziarna losuje inaczej przy każdym przebiegu).
static func _fixed_rng(value: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = value
	return r

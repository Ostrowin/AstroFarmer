extends "res://tests/_forest_look_stage.gd"
## Krok 0 lasu: czas klatki w stałych kadrach, z farmerem i interfejsem (docs/Las_nowy_styl_plan.md, punkt 10).
## Uruchom przy wolnej karcie (bez --fixed-fps):
##   ./tests/_forest_look_run.ps1 bench
## Każdy kadr liczony jest dwa razy, w dwóch osobnych przejściach, więc widać, czy wynik nie zależy od nagrzania karty.
## Po "--": parts (koszt części w kadrach PART_VIEWS) albo parts=ref,village, once (jedno przejście),
## only=ref,canyon (kadry), look=old|new, tag=nazwa, fresh (kadry od nowa), limit=sekundy.
## Wynik: konsola i user://forest_look/bench.txt, dopisywany po każdej linii, więc przerwany pomiar nie przepada.

const LIMIT_MS := 15.0
const PART_VIEWS := ["ref", "canyon", "hollow"]

## "kadr pora" -> [mediana z każdego przejścia]
var _results := {}
var _file: FileAccess


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await prepare(1800.0)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	if not await open_forest():
		return
	_open_file()
	var with_parts: Array = []
	if args.has("parts"):
		with_parts = PART_VIEWS if args["parts"] == "parts" or args["parts"] == "" else Array((args["parts"] as String).split(","))
	var passes := 1 if args.has("once") else 2
	for p in passes:
		for id: String in wanted():
			for time: String in views[id]["times"]:
				await show_view(id, time, 2.5)
				hud.visible = true  # interfejs liczymy w każdym kadrze
				await _measure("%s %s" % [id, time])
				if p == passes - 1 and with_parts.has(id):
					await _measure_parts()
	if _results.is_empty():
		return
	_say("\n== Podsumowanie: GPU w ms, mediana (limit bez walki %.0f ms)" % LIMIT_MS)
	for key: String in _results:
		var r: Array = _results[key]
		_say("%-16s %-16s%s" % [key, " / ".join(r.map(func(x: float) -> String: return "%.2f" % x)),
			"  PONAD LIMIT" if _mean(r) > LIMIT_MS else ""])
	print("Wynik: ", _file.get_path_absolute() if _file else "tylko w konsoli")
	finish()


func _say(text: String) -> void:
	print(text)
	if _file:
		_file.store_line(text)
		_file.flush()


func _open_file() -> void:
	var dir := ProjectSettings.globalize_path("user://forest_look")
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join("bench%s.txt" % (("_" + args["tag"]) if args.has("tag") else ""))
	_file = FileAccess.open(path, FileAccess.WRITE)
	if _file == null:
		push_warning("Nie można pisać do " + path)


func _measure(view: String) -> void:
	var gpu: Array[float] = []
	var frame: Array[float] = []
	await frames(30)
	var last := Time.get_ticks_usec()
	for i in 240:
		await frames(1)
		var now := Time.get_ticks_usec()
		frame.append((now - last) / 1000.0)
		last = now
		gpu.append(_gpu())
	gpu.sort()
	frame.sort()
	(_results.get_or_add(view, []) as Array).append(_median(gpu))
	_say("## %s: GPU %.2f ms (95%% klatek do %.2f), cała klatka %.2f ms (95%% do %.2f), CPU obrazu %.2f ms, %.2f mln trójkątów, %d wywołań" % [
		view, _median(gpu), gpu[int(gpu.size() * 0.95)], _median(frame), frame[int(frame.size() * 0.95)],
		RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()) + RenderingServer.get_frame_setup_time_cpu(),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


## Na przemian pełna klatka i klatka bez jednej części, więc nagrzanie karty się znosi.
func _measure_parts() -> void:
	var parts := _parts()
	for key: String in parts:
		var toggle: Callable = parts[key]
		var diff: Array[float] = []
		for r in 3:
			var a := _median(await _sample(24))
			toggle.call(false)
			var b := _median(await _sample(24))
			toggle.call(true)
			diff.append(a - b)
		_say("   %5.2f ms (±%.2f)  %s" % [_median(diff), (diff.max() - diff.min()) * 0.5, key])


## Części klatki: false wyłącza część, true przywraca ją jak w grze.
func _parts() -> Dictionary:
	var root := level.get_node("Level")
	var giants: Array[Node] = []
	for n in root.get_node("Mushrooms").get_children():
		if n is MultiMeshInstance3D and n.name != &"Glowcaps":
			giants.append(n)
	var small: Array[Node] = []  # w nowym wyglądzie Glowcapy należą do detali
	if root.has_node("Mushrooms/Glowcaps"):
		small.append(root.get_node("Mushrooms/Glowcaps"))
	var actors: Array[Node] = []
	actors.append_array(beasts)
	actors.append_array(made)
	var groups := {
		"olbrzymy i Bellcapy": giants,
		"Glowcapy": small,
		"detale": [root.get_node("Details")],
		"półki": [root.get_node("Shelves")],
		"jaskinie": [root.get_node("Caves")],
		"zarodniki pod kapeluszami": [root.get_node("Spores")],
		"wioska": [root.get_node("Village")],
		"Polana": [root.get_node("Glade")],
		"góry": [root.get_node("Mountains")],
		"stwory i bossowie": actors,
		"farmer": [player.get_node("Visual")],
		"interfejs": [hud],
	}
	var out := {}
	for key: String in groups:
		var nodes: Array = groups[key]
		out[key] = func(on: bool) -> void:
			for n: Node in nodes:
				n.set("visible", on)
	# Ziemia zostaje, znika tylko jej rysunek (grzybnia, skała, porost).
	var ground := terrain.get_node("Mesh") as MeshInstance3D
	var painted := ground.material_override
	var flat := StandardMaterial3D.new()
	flat.albedo_color = Color(0.12, 0.1, 0.16)
	out["rysunek ziemi"] = func(on: bool) -> void: ground.material_override = painted if on else flat
	var vp := get_viewport()
	var aa := vp.screen_space_aa
	var glow := env.glow_enabled
	var fog := env.fog_enabled
	out["wszystkie cienie świateł"] = func(on: bool) -> void: Display.set_shadows(on, false)
	out["poświata"] = func(on: bool) -> void: env.glow_enabled = on and glow
	out["mgła"] = func(on: bool) -> void: env.fog_enabled = on and fog
	out["wygładzanie"] = func(on: bool) -> void: vp.screen_space_aa = aa if on else Viewport.SCREEN_SPACE_AA_DISABLED
	out["44% pikseli mniej (75% boku)"] = func(on: bool) -> void: vp.scaling_3d_scale = 1.0 if on else 0.75
	return out


func _sample(n: int) -> Array[float]:
	await frames(10)
	var out: Array[float] = []
	for i in n:
		await frames(1)
		out.append(_gpu())
	return out


func _gpu() -> float:
	return RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())


static func _median(a: Array[float]) -> float:
	var b := a.duplicate()
	b.sort()
	return b[b.size() / 2]


static func _mean(a: Array) -> float:
	var sum := 0.0
	for x: float in a:
		sum += x
	return sum / a.size()

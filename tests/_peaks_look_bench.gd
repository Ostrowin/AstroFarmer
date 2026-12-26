extends "res://tests/_peaks_look_stage.gd"
## Krok 0 Szczytów: czas klatki w stałych kadrach, z farmerem i interfejsem (docs/Szczyty_nowy_styl_plan.md, punkt 6).
## Uruchom przy wolnej karcie (bez --fixed-fps):
##   ./tests/_peaks_look_run.ps1 bench
## Kadry każdego poziomu liczone są w dwóch osobnych przejściach, więc widać, czy wynik nie zależy od nagrzania karty.
## Po "--": parts (koszt części w kadrach PART_VIEWS) albo parts=ref,arena4, once (jedno przejście),
## only=ref,robot (kadry), look=old|new, tag=nazwa, fresh (kadry od nowa), limit=sekundy.
## Wynik: konsola i user://peaks_look/bench.txt (zapisywany po każdym kadrze).

const LIMIT_MS := 15.0
const PART_VIEWS := ["ref", "springs", "hollow", "glacier3", "ark_reactor", "arena4"]
const DETAILS := ["frostspire", "chimeglass", "snow_rock", "frost_grass", "frost_thistle", "moss_tuft", "scree", "icicles",
	"rime", "serac", "heater_bloom"]

## "kadr pora" -> [mediana z każdego przejścia]
var _results := {}
var _lines := PackedStringArray()


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await prepare(3000.0)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var with_parts: Array = []
	if args.has("parts"):
		with_parts = PART_VIEWS if args["parts"] == "parts" or args["parts"] == "" else Array((args["parts"] as String).split(","))
	var passes := 1 if args.has("once") else 2
	var levels := wanted_levels()
	if levels.is_empty():
		return
	for number in levels:
		if not await open_peaks(number):
			return
		_say("\n== Poziom %d" % number)
		for p in passes:
			for id: String in wanted(number):
				for time: String in views[id]["times"]:
					await show_view(id, time, 2.5)
					hud.visible = true  # interfejs liczymy w każdym kadrze
					await _measure("%s %s" % [id, time])
					if p == passes - 1 and with_parts.has(id):
						await _measure_parts()
					_save()  # przerwany pomiar zostawia gotowe kadry
	_say("\n== Podsumowanie: GPU w ms, mediana (limit bez walki %.0f ms)" % LIMIT_MS)
	for key: String in _results:
		var r: Array = _results[key]
		_say("%-20s %-16s%s" % [key, " / ".join(r.map(func(x: float) -> String: return "%.2f" % x)),
			"  PONAD LIMIT" if _mean(r) > LIMIT_MS else ""])
	_save()
	finish()


func _say(text: String) -> void:
	print(text)
	_lines.append(text)


func _save() -> void:
	var dir := ProjectSettings.globalize_path("user://peaks_look")
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join("bench%s.txt" % (("_" + str(args["tag"])) if args.has("tag") else ""))
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("Nie zapisano " + path)
		return
	file.store_string("\n".join(_lines) + "\n")
	file.close()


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
	level.set_process(false)  # inaczej co klatkę włącza z powrotem góry i mgłę przestrzenną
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
	level.set_process(true)


## Części klatki: false wyłącza część, true przywraca ją jak w grze. Rzeczy i tak ukrytych nie ma na liście.
func _parts() -> Dictionary:
	var root := level.get_node("Level")
	var springs: Array = landmarks.get_children()
	springs.erase(landmarks.robot)
	var actors: Array = []
	actors.append_array(beasts)
	actors.append_array(made)
	var groups := {
		"wszystkie detale": [root.get_node("Details")],
		"robot": [landmarks.robot],
		"źródła i para": springs,
		"śnieg w powietrzu i czapa": [weather],
		"góry w tle": [root.get_node("Mountains")],
		"stwory i bossowie": actors,
		"farmer": [player.get_node("Visual")],
		"interfejs": [hud],
	}
	for kind: String in DETAILS:
		groups["detal " + kind] = root.get_node("Details").get_children().filter(
			func(n: Node) -> bool: return n is MultiMeshInstance3D and String(n.name).begins_with(kind))
	if stage2:
		groups["Dolina"] = [stage2.hollow]
		groups["hala"] = [stage2.hall]
	if stage2 is PeaksStage3:
		var s3 := stage2 as PeaksStage3
		groups["Arka, cała"] = [s3.ark]
		groups["Arka, wnętrze"] = [s3.ark.interior]
		groups["tunele"] = Array(s3.tunnels)
		groups["pokrywy lodu nad tunelami"] = [terrain.ice3]
		groups["płyta lodu i woda"] = [s3.plate]
		groups["seraki"] = get_tree().get_nodes_in_group("serac")
	var out := {}
	for key: String in groups:
		var nodes: Array = (groups[key] as Array).filter(func(n: Variant) -> bool: return n != null and n.get("visible") == true)
		if nodes.is_empty():
			continue
		out[key] = func(on: bool) -> void:
			for n: Node in nodes:
				n.set("visible", on)
	# Ziemia zostaje, znika tylko jej rysunek (śnieg, lód, skała).
	var ground := terrain.get_node("Mesh") as MeshInstance3D
	var painted := ground.material_override
	var flat := StandardMaterial3D.new()
	flat.albedo_color = Color(0.8, 0.8, 0.85)
	out["rysunek ziemi"] = func(on: bool) -> void: ground.material_override = painted if on else flat
	var vp := get_viewport()
	var aa := vp.screen_space_aa
	var glow := env.glow_enabled
	var fog := env.fog_enabled
	out["wszystkie cienie świateł"] = func(on: bool) -> void: Display.set_shadows(on, false)
	out["poświata"] = func(on: bool) -> void: env.glow_enabled = on and glow
	out["mgła"] = func(on: bool) -> void: env.fog_enabled = on and fog
	if env.volumetric_fog_enabled:
		out["mgła przestrzenna"] = func(on: bool) -> void: env.volumetric_fog_enabled = on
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

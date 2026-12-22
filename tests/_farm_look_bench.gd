extends "res://tests/_farm_look_stage.gd"
## Krok 0 farmy: czas klatki pustej i pełnej farmy z farmerem i interfejsem (docs/Farma_nowy_styl_plan.md, punkt 8).
## Uruchom (z oknem, przy wolnej karcie, bez --fixed-fps):
##   Godot_v4.7.2-stable_win64_console.exe --path . --windowed --resolution 1920x1080 res://tests/_farm_look_bench.tscn
## Kolejność: pusta, pełna, pusta, pełna. Dwa przebiegi pokazują, czy wynik nie zależy od nagrzania karty.
## Po "--": parts (na pełnej farmie: koszt upraw, płotu, maszyn, farmera, interfejsu i ustawień obrazu),
## once (jeden przebieg), only=ref,play,home (kadry), look=old|new.

const LIMIT_MS := 15.0

## "kadr pora" -> {"pusta": [mediany], "pełna": [mediany]}
var _results := {}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await prepare()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var only: PackedStringArray = String(args.get("only", "ref,play,home")).split(",")
	var passes := 1 if args.has("once") else 2
	for p in passes:
		for full: bool in [false, true]:
			await open_farm(full)
			var state := "pełna" if full else "pusta"
			for id: String in VIEWS:
				if not only.has(id):
					continue
				for time: String in ["day", "night"]:
					await show_view(id, time)
					hud.visible = true  # interfejs liczymy w każdym kadrze
					await _measure(state, "%s %s" % [id, time])
					if args.has("parts") and full and p == passes - 1:
						await _measure_parts()
	print("\n== Podsumowanie: GPU w ms, mediana (limit bez walki %.0f ms)" % LIMIT_MS)
	for key: String in _results:
		var r: Dictionary = _results[key]
		print("%-12s pusta %-14s pełna %-14s różnica %.2f%s" % [key, _list(r["pusta"]), _list(r["pełna"]),
			_mean(r["pełna"]) - _mean(r["pusta"]), "  PONAD LIMIT" if _mean(r["pełna"]) > LIMIT_MS else ""])
	await close()
	get_tree().quit()


func _measure(state: String, view: String) -> void:
	var gpu: Array[float] = []
	var frame: Array[float] = []
	await frames(30)
	var last := Time.get_ticks_usec()
	for i in 240:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		frame.append((now - last) / 1000.0)
		last = now
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
	gpu.sort()
	frame.sort()
	((_results.get_or_add(view, {}) as Dictionary).get_or_add(state, []) as Array).append(_median(gpu))
	print("## %s %s: GPU %.2f ms (95%% klatek do %.2f), cała klatka %.2f ms (95%% do %.2f), CPU obrazu %.2f ms, %.2f mln trójkątów, %d wywołań" % [
		state, view, _median(gpu), gpu[int(gpu.size() * 0.95)], _median(frame), frame[int(frame.size() * 0.95)],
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
		print("   %5.2f ms (±%.2f)  %s" % [_median(diff), (diff.max() - diff.min()) * 0.5, key])


func _parts() -> Dictionary:
	var groups := {"uprawy": [], "płot": [], "drony i doki": [], "kłoda i pole ryżu": [],
		"traktor": [level.get("tractor")], "farmer": [player.get_node("Visual")], "interfejs": [hud]}
	for c in farm.get_children():
		if c is Plant:
			groups["uprawy"].append(c)
		elif c is FencePost or c.name == &"Rails":
			groups["płot"].append(c)
		elif c is DroneDock or c is WateringDrone:
			groups["drony i doki"].append(c)
		elif c is MushroomLog or c is RicePaddy:
			groups["kłoda i pole ryżu"].append(c)
	var out := {}
	for key: String in groups:
		var nodes: Array = groups[key]
		out[key] = func(on: bool) -> void:
			for n: Node in nodes:
				n.set("visible", on)
	var vp := get_viewport()
	var aa := vp.screen_space_aa
	var shadows := Display.shadows
	var glow := env.glow_enabled
	var fog := env.fog_enabled
	out["wszystkie cienie świateł"] = func(on: bool) -> void: Display.set_shadows(on and shadows, false)
	out["poświata"] = func(on: bool) -> void: env.glow_enabled = on and glow
	out["mgła"] = func(on: bool) -> void: env.fog_enabled = on and fog
	out["wygładzanie"] = func(on: bool) -> void: vp.screen_space_aa = aa if on else Viewport.SCREEN_SPACE_AA_DISABLED
	return out


func _sample(n: int) -> Array[float]:
	await frames(10)
	var out: Array[float] = []
	for i in n:
		await get_tree().process_frame
		out.append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
	return out


static func _median(a: Array[float]) -> float:
	var b := a.duplicate()
	b.sort()
	return b[b.size() / 2]


static func _mean(a: Array) -> float:
	var sum := 0.0
	for x: float in a:
		sum += x
	return sum / a.size()


static func _list(a: Array) -> String:
	return " / ".join(a.map(func(x: float) -> String: return "%.2f" % x))

extends "res://tests/_farm_look_stage.gd"
## Ile kosztuje nowa trawa farmy i ile dają tańsze zasięgi (FarmLook.NEAR i FAR), na pełnej farmie nocą i w dzień.
##   Godot ... --windowed --resolution 1920x1080 res://tests/_farm_grass_bench.tscn -- look=new
## Każdy wariant na przemian z pełną wersją, wynik to mediana różnic.

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await prepare()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	await open_farm(true)
	var look := level.get_node("FarmLook") as FarmLook
	var grass := look.get_node("Grass") as Node3D
	var trees: Array = ["TreeScatter", "GroveScatter", "HillTrees"].map(func(n: String) -> Node3D: return level.get_node("Valley/" + n))
	var variants := {
		"bez trawy": func(on: bool) -> void: grass.visible = on,
		"blisko 14 m": func(on: bool) -> void: _ranges(grass, FarmLook.NEAR if on else 14.0, FarmLook.FAR),
		"daleko 48 m": func(on: bool) -> void: _ranges(grass, FarmLook.NEAR, FarmLook.FAR if on else 48.0),
		"blisko 14, daleko 48 m": func(on: bool) -> void: _ranges(grass, FarmLook.NEAR if on else 14.0, FarmLook.FAR if on else 48.0),
		"bez drzew": func(on: bool) -> void: trees.map(func(t: Node3D) -> void: t.visible = on),
		"bez starej chatki": func(on: bool) -> void: (level.get_node("Valley/Hut") as Node3D).visible = on,
	}
	for view: Array in [["play", "night"], ["home", "night"], ["play", "day"]]:
		await show_view(view[0], view[1])
		hud.visible = true
		print("## %s %s: %.2f ms" % [view[0], view[1], await _gpu(60)])
		for key: String in variants:
			var diff: Array[float] = []
			for r in 3:
				var a: float = await _gpu(20)
				variants[key].call(false)
				var b: float = await _gpu(20)
				variants[key].call(true)
				diff.append(a - b)
			diff.sort()
			print("   -%.2f ms (%.2f..%.2f)  %s" % [diff[1], diff[0], diff[2], key])
	await close()
	get_tree().quit()


func _ranges(grass: Node3D, near: float, far: float) -> void:
	for node: MultiMeshInstance3D in grass.get_children():
		if node.visibility_range_begin > 0.0:
			node.visibility_range_begin = near
			node.visibility_range_end = far
		else:
			node.visibility_range_end = near


func _gpu(n: int) -> float:
	await frames(12)
	var out: Array[float] = []
	for i in n:
		await get_tree().process_frame
		out.append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
	out.sort()
	return out[n / 2]

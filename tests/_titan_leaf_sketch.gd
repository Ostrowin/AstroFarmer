extends Node
## Szkic nowych liści i pnączy olbrzymów (krok 8 planu bagna) na prawdziwej mapie, bez zmian w grze.
## O: drzewa z gry (z look=new już nowe, bez look=new stare), A: wielkie liście, B: parasole (przyjęte), C: chmury z liśćmi.
##   Godot_v4.7.2-stable_win64_console.exe --path . --windowed --resolution 1920x1080 --fixed-fps 60 res://tests/_titan_leaf_sketch.tscn -- look=new shots=FOLDER [styles=O,A,B,C] [views=far,under,limb] [time=0.45]

const SEED := 4242
const TIPS := "res://art/source/look_frames/godot_src/titan_tips.json"  # końce konarów z tools/blender/marsh_titans.py


class Crown extends MarshFlora:
	func build_for(info: Dictionary, limbs: Array, style: String, seed_n: int) -> ArrayMesh:
		_rng.seed = Seeds.derive(seed_n, "titan_crown")
		for tip: Dictionary in info["tips"]:
			var p: Array = tip["p"]
			var c := Vector3(p[0], p[1], p[2])
			match style:
				"A": _tuft(c, float(tip["r"]))
				"B": _parasol(c, float(tip["r"]))
				"C": _cloud(c, float(tip["r"]))
		for limb: Array in limbs:
			_vines(limb)
		var m := ArrayMesh.new()
		var tris := 0
		for surf_name: String in _surfs:
			var s: Surf = _surfs[surf_name]
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = s.verts
			arr[Mesh.ARRAY_NORMAL] = s.normals
			arr[Mesh.ARRAY_TEX_UV] = s.uvs
			arr[Mesh.ARRAY_COLOR] = s.colors
			arr[Mesh.ARRAY_INDEX] = s.indices
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			m.surface_set_material(m.get_surface_count() - 1, MarshProps.material(surf_name, "titan"))
			tris += s.indices.size() / 3
		print("korona ", style, " trojkatow ", tris)
		return m

	func _core(c: Vector3, r: Vector3) -> void:
		_blob("Cushion", c, r, 1, 0.12, func(d: Vector3, _k: float) -> Color:
			var q := LEAF_LO.lerp(LEAF_HI, smoothstep(-0.2, 1.0, d.y) * 0.45) * 0.8
			q.a = 0.0
			return q)

	## A: kopuła z liści ok. 2,5-3 m na ciemnym rdzeniu.
	func _tuft(c: Vector3, r: float) -> void:
		_core(c, Vector3(r * 0.62, r * 0.3, r * 0.62))
		var n := roundi(24.0 * r / 5.5)
		for i in n:
			var t := (i + 0.5) / n
			var a := i * GOLDEN
			var q := sqrt(t) * r * 0.72
			var at := c + Vector3(cos(a) * q, r * 0.32 * (1.0 - t * 1.1), sin(a) * q)
			_big_leaf(at, a + _rng.randf_range(-0.4, 0.4), lerpf(-0.25, 0.85, t) + _rng.randf_range(-0.15, 0.15), r * _rng.randf_range(0.46, 0.58))

	## B: parasol z kilkunastu ogromnych liści, 5-8 m każdy.
	func _parasol(c: Vector3, r: float) -> void:
		_core(c, Vector3(r * 0.25, r * 0.22, r * 0.25))
		var turn := _rng.randf() * TAU
		for ring: Array in [[8, 1.3, 0.12, -0.42], [5, 0.85, 0.42, 0.0]]:
			for i in int(ring[0]):
				var a: float = turn + TAU * i / int(ring[0]) + float(ring[2]) + _rng.randf_range(-0.12, 0.12)
				var d := Vector3(cos(a), 0, sin(a))
				var l: float = r * float(ring[1]) * _rng.randf_range(0.88, 1.1)
				var up: float = r * float(ring[2])
				var pts := _spline(PackedVector3Array([c, c + d * l * 0.4 + Vector3(0, up + r * 0.2, 0), c + d * l * 0.8 + Vector3(0, up + r * 0.02, 0), c + d * l + Vector3(0, up + r * float(ring[3]), 0)]), 3)
				var tint := _rng.randf_range(0.82, 1.05)
				_leaf("BigLeaf", pts, r * 0.72, d, LEAF_LO * tint, LEAF_LO.lerp(LEAF_HI, 0.8) * tint, _paddle, 0.22)

	## C: gładka poducha, z brzegu zwisają wielkie liście.
	func _cloud(c: Vector3, r: float) -> void:
		_cushion(c, r * 0.95, r * 0.34, 5)
		var n := 9
		for i in n:
			var a := TAU * i / n + _rng.randf_range(-0.2, 0.2)
			_big_leaf(c + Vector3(cos(a) * r * 0.78, -r * 0.06, sin(a) * r * 0.78), a, _rng.randf_range(0.7, 1.15), r * _rng.randf_range(0.42, 0.62))

	func _vines(limb: Array) -> void:
		var n := limb.size()
		for u: float in [0.35, 0.6, 0.85]:
			var f := (u + _rng.randf_range(-0.07, 0.07)) * (n - 1)
			var k := mini(int(f), n - 2)
			var a := MarshTitans._v(limb[k]["p"]).lerp(MarshTitans._v(limb[k + 1]["p"]), f - k)
			var at := a - Vector3(0, float(limb[k]["r"]) * 0.7, 0)
			var l := _rng.randf_range(7.0, 17.0)
			var side := Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1))
			_tube("Curl", _spline(PackedVector3Array([at, at + side - Vector3(0, l * 0.35, 0), at - side * 0.6 - Vector3(0, l * 0.7, 0), at - Vector3(0, l, 0)]), 3), 0.3, 0.14, 7, STEM_LO, STEM_HI)
			_drop(at - Vector3(0, l, 0), 0.75)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	GameState.save_path = "user://test_titan_leaf.json"
	GameState.new_game(SEED)
	GameState.time_of_day = float(args.get("time", "0.45"))
	GameState.start_run({}, {"biome": &"marsh"})
	var marsh := (load("res://scenes/levels/expedition_marsh.tscn") as PackedScene).instantiate()
	marsh.set("return_scene", "")
	var terrain := marsh.get_node("Level/Terrain") as MarshTerrain
	terrain.terrain_seed = SEED
	add_child(marsh)
	await _frames(10)
	(marsh.get_node("HUD") as CanvasLayer).visible = false
	(marsh.get("day_night") as DayNight).drive_clock = false
	(marsh.get("director") as SpawnDirector).enabled = false
	var player := marsh.get_node("Player") as Player
	player.process_mode = Node.PROCESS_MODE_DISABLED
	var titans := marsh.get_node("Level/Titans") as MarshTitans
	var tips: Array = JSON.parse_string(FileAccess.get_file_as_string(TIPS))
	var styles: PackedStringArray = (args.get("styles", "O,A,B,C") as String).split(",")
	var crowns := {"O": []}
	var bare: Array = []  # [węzeł, siatka dziś, siatka bez mchu i starych kropli]
	for i in terrain.titans.size():
		var variant: int = terrain.titans[i]["variant"]
		var holder := titans.get_node("Titan%d" % i)
		var info: Dictionary = tips[variant]
		for mi: MeshInstance3D in holder.find_children("*", "MeshInstance3D", true, false):
			if mi.name.begins_with("Leaves"):
				crowns["O"].append(mi)
			else:
				var h: Array = info["hollow"]
				bare.append([mi, _surface_list(mi), Vector3(h[0], h[1], h[2])])
		for style in styles:
			if style == "O":
				continue
			var node := MeshInstance3D.new()
			node.mesh = Crown.new().build_for(info, MarshTitans.data(variant)["limbs"], style, variant + 1)
			holder.add_child(node)
			if not crowns.has(style):
				crowns[style] = []
			crowns[style].append(node)
	await _frames(5)
	(marsh.get("mood") as MarshMood).set_style(&"A")
	var hidden := StandardMaterial3D.new()
	hidden.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	hidden.albedo_color = Color(0, 0, 0, 0)
	var cam := Camera3D.new()
	cam.fov = 62.0
	cam.far = 900.0
	add_child(cam)
	cam.current = true
	var t0: Dictionary = titans.titans[0]
	var c: Vector3 = t0["center"]
	# Z lądowiska: tak gracz widzi olbrzyma na starcie (kadr "pad" z _look_bench).
	var pad := Vector3(terrain.pad_center.x, 0, terrain.pad_center.y)
	var near := pad
	var gap := INF
	for q: Vector2 in terrain.channels[0]["points"]:
		if q.distance_to(terrain.pad_center) < gap:
			gap = q.distance_to(terrain.pad_center)
			near = Vector3(q.x, 0, q.y)
	var go := (near - pad).normalized()
	var limb: PackedVector3Array = t0["limbs"][0][0]
	var lr: PackedFloat32Array = t0["limbs"][0][1]
	var along := (limb[5] - limb[2]).normalized()
	var stand := limb[4] + Vector3(0, lr[4] * 0.95, 0)
	var views := {
		"far": [pad + go * 9.0 + Vector3(0, terrain.mesh_height_at(pad.x, pad.z) + 3.2, 0), pad + go * 100.0 + Vector3(0, 31.0, 0), pad + go * 19.0 - Vector3(-go.z, 0, go.x) * 2.0],
		"under": _spot(terrain, [t0], 55.0, 2.6, [Vector3(0, 25, 0), Vector3(0, 45, 0), Vector3(0, 12, 0)], 23.0),
		"shelves": [t0["shelves"][6] + (t0["shelves"][6] - Vector3(c.x, t0["shelves"][6].y, c.z)).normalized() * 11.0 + Vector3(0, 5.0, 0), t0["shelves"][4], t0["shelves"][6]],
		"limb": [limb[2] + Vector3(0, lr[2] + 2.6, 0), stand + along * 6.0 + Vector3(0, 1.8, 0), stand],
	}
	for name: String in (args.get("views", "far,under,limb") as String).split(","):
		var v: Array = views[name]
		var eye: Vector3 = v[0]
		eye.y = maxf(eye.y, terrain.mesh_height_at(eye.x, eye.z) + 1.8)
		cam.look_at_from_position(eye, v[1])
		var foot: Vector3 = v[2]
		player.global_position = foot if name in ["limb", "shelves"] else terrain.floor_point(foot.x, foot.z)
		(player.get_node("Visual") as Node3D).rotation.y = atan2(-(foot - eye).x, -(foot - eye).z)
		for style in styles:
			for key: String in crowns:
				for n: Node3D in crowns[key]:
					n.visible = key == style
			for b: Array in bare:
				for s: int in b[1]:
					(b[0] as MeshInstance3D).set_surface_override_material(s, b[1][s] if style == "O" else hidden)
			await _frames(40)
			get_viewport().get_texture().get_image().save_png((args["shots"] as String).path_join("%s_%s.png" % [name, style]))
	get_tree().quit()


## Miejsce kamery wokół olbrzyma, z którego widać pień i koronę: [oko, cel, stopy farmera].
func _spot(terrain: MarshTerrain, around: Array, dist: float, up: float, goals: Array, aim: float) -> Array:
	var space := get_viewport().find_world_3d().direct_space_state
	var best := []
	var top := -INF
	for i in 72 * around.size():
		var c: Vector3 = around[i / 72]["center"]
		var d := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 72.0)
		var eye := c + d * dist
		if maxf(absf(eye.x), absf(eye.z)) > terrain.half_size - 15.0:
			continue
		eye.y = maxf(terrain.mesh_height_at(eye.x, eye.z), 0.0) + up
		var side := d.cross(Vector3.UP)
		var score := 0.0
		for g: Vector3 in goals:
			for w: float in [-22.0, -10.0, 0.0, 10.0, 22.0]:
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, c + g + side * w, 1))
				var seen := 1.0 if hit.is_empty() else eye.distance_to(hit["position"]) / eye.distance_to(c + g + side * w)
				score += minf(seen, 0.8)
		var foot := eye - d * (9.0 if up < 4.0 else 14.0) + side * 1.5
		var ground := terrain.mesh_height_at(foot.x, foot.z)
		if ground < 0.1:
			score -= 2.0
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, Vector3(foot.x, maxf(ground, 0.0) + 1.0, foot.z), 1)).is_empty():
			score -= 4.0
		if score > top:
			top = score
			best = [eye, c + Vector3(0, aim, 0), foot]
	return best


## Powierzchnie, które nowe pnącza zastępują: numer -> materiał.
func _surface_list(mi: MeshInstance3D) -> Dictionary:
	var out := {}
	for s in mi.mesh.get_surface_count():
		var src := mi.mesh.surface_get_material(s)
		if src and (src.resource_name.begins_with("MossBeard") or src.resource_name.begins_with("HoneyBead")):
			out[s] = mi.get_surface_override_material(s)
	return out


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

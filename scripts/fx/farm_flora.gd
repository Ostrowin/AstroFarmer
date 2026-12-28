class_name FarmFlora
extends Node3D
## Drzewa, skały i mała flora farmy w nowym wyglądzie (docs/Farma_nowy_styl_plan.md, krok 7). Tworzy ją FarmLook.
## Układ jest stały, taki sam w każdym zapisie: gaje jednego koloru, między nimi polany do sadzenia i budowania.
## Rzeczy gracza mają pierwszeństwo: drzewo albo skała, która wypadłaby na uprawie lub budowli, w tej wizycie nie powstaje,
## a mała flora (bez kolizji) chowa się na zajętych polach i wraca, gdy pole się zwolni.

const LAYOUT := 77
const PALETTES := {
	"tree_pink": [["55307a", "a068b4"], ["d8407e", "ffa0c0"]],
	"tree_yellow": [["55307a", "a068b4"], ["ff9a2c", "ffd850"]],
	"tree_teal": [["55307a", "a068b4"], ["2496bc", "74f0f0"]],
	"jelly": [["4a2c9a", "8f62e0"], ["e04c3c", "ff9a4c"], ["ff7a3c", "ffc860"], ["5a34b4", "a672f0"]],
	"cap": [["9a8cc4", "f0dcd8"], ["5a35b0", "9a68e6"], ["b04a80", "ff9a90"], ["d8c8f0", "fff0dc"]],
	"coral": [["6a3490", "b070d0"], ["e04a58", "ff8a58"], ["ffa040", "ffe070"]],
	"boulder": [["48496a", "9898b4"], [], [], [], [], ["2cb094", "60e8b0"]],
	"pillar": [["40416a", "8c8cac"], [], [], [], [], ["2cb094", "60e8b0"]],
	"crystal": [["7a3ad0", "ff9ae0"], ["48496a", "9898b4"]],
	"plates_a": [["2f2a78", "5a4ab0"], ["c83a88", "ff9ad0"], ["6a3cc0", "b488f4"], ["48c8d8", "c0fff8"]],
	"plates_b": [["2f2a78", "5a4ab0"], ["1c7fa4", "58d4e0"], ["6a3cc0", "b488f4"], ["ff8cc0", "ffd0e8"]],
	"pipes_a": [["c83a88", "ff94c8"], ["4a2c9a", "9a68e6"], ["ff8ad0", "ffe0f0"]],
	"pipes_b": [["5a34b4", "a878f0"], ["1c8f9a", "62e4d4"], ["38c8e8", "a0fff0"]],
	"pillow_a": [["2c48b8", "6a9cff"], ["9a68e6", "d0b0ff"], ["3a2f90", "6a5cd0"], ["ff8cc0", "ffd0e8"]],
	"pillow_b": [["b03a92", "f58ad0"], ["7a3ac0", "b888f8"], ["3a2f90", "6a5cd0"], ["58d8f0", "c0fff8"]],
	"egg_a": [["6a34b8", "c08cff"], ["1c8f98", "3cc8b4"]],
	"egg_b": [["2338b8", "4a7cff"], ["c83a78", "ff8cb4"]],
	"curl": [["4a2ca8", "9a62f0"], ["8a50f0", "e0a0ff"]],
}
const TREES := ["tree", "jelly", "cap", "coral"]
const LEAF := ["tree_pink", "tree_yellow", "tree_teal"]
const SMALL := ["plates", "pipes", "pillow", "egg", "curl"]
## Wokół domu nie ma gajów, tylko rzeczy z listy HOME.
const HOME_CLEAR := 36.0
## Puste polany w dolinie: miejsce na sadzenie i przyszłą rozbudowę (środek, promień).
const GLADES := [[Vector2(-66, 40), 16.0], [Vector2(58, -62), 16.0], [Vector2(-46, -80), 16.0], [Vector2(118, 14), 16.0], [Vector2(-128, -8), 19.0], [Vector2(16, -120), 16.0]]
## Polany, od których liczy się układ gajów. Dwie zabrało jezioro, ale lista zostaje, żeby żadne drzewo się nie przesunęło.
const LAYOUT_GLADES := [[Vector2(60, 76), 19.0], [Vector2(-66, 40), 16.0], [Vector2(58, -62), 16.0], [Vector2(-46, -80), 16.0], [Vector2(-24, 122), 16.0], [Vector2(118, 14), 16.0]]
## Wolne od gajów i skał miejsca budynków (środek, promień).
const PLACES := [[Vector2(0, -14), 5.0], [Vector2(-8, -3), 6.0], [Vector2(-12, 1.2), 4.0], [Vector2(-4, 9.5), 5.0]]
## Ręcznie wokół domu: gatunek, paleta, wariant, miejsce, obrót, skala.
const HOME := [
	["tree", "tree_pink", 0, Vector2(13.2, -14.5), 0.4, 1.0], ["tree", "tree_yellow", 1, Vector2(17.5, -24.0), 2.0, 1.0], ["tree", "tree_teal", 2, Vector2(-17.5, -11.0), 1.0, 1.0],
	["tree", "tree_pink", 3, Vector2(-21.5, -19.0), 3.0, 1.1], ["tree", "tree_yellow", 0, Vector2(-7.5, -21.0), 4.4, 0.95], ["tree", "tree_pink", 1, Vector2(20.0, 8.5), 5.0, 0.95],
	["tree", "tree_teal", 3, Vector2(24.5, -9.0), 0.0, 1.05], ["tree", "tree_yellow", 2, Vector2(-19.5, 8.0), 2.6, 1.0], ["tree", "tree_pink", 2, Vector2(-9.0, 21.0), 1.6, 1.0],
	["jelly", "jelly", 0, Vector2(-12.6, -12.5), 0.0, 1.0], ["jelly", "jelly", 1, Vector2(-15.8, -17.5), 1.2, 0.9], ["jelly", "jelly", 0, Vector2(27.0, -20.0), 2.0, 1.1],
	["cap", "cap", 0, Vector2(18.5, -4.0), 0.5, 1.0], ["cap", "cap", 1, Vector2(21.6, -1.6), 2.5, 0.75], ["cap", "cap", 2, Vector2(4.5, -29.0), 0.0, 1.1], ["cap", "cap", 1, Vector2(-18.5, 15.0), 1.0, 1.0],
	["coral", "coral", 0, Vector2(12.4, -8.6), 0.2, 1.0], ["coral", "coral", 1, Vector2(-14.8, 6.4), 1.2, 1.0], ["coral", "coral", 2, Vector2(14.5, 12.5), 2.2, 1.0], ["coral", "coral", 1, Vector2(-6.4, -9.4), 0.7, 0.9],
	["pillar", "pillar", 0, Vector2(7.4, -18.0), 0.3, 1.0], ["pillar", "pillar", 1, Vector2(-4.8, -17.8), 1.0, 0.85],
	["boulder", "boulder", 0, Vector2(11.4, -5.6), 0.6, 1.0], ["boulder", "boulder", 1, Vector2(-13.5, 8.8), 2.0, 1.0], ["boulder", "boulder", 2, Vector2(9.4, 11.6), 1.0, 1.0],
	["crystal", "crystal", 0, Vector2(13.4, -3.6), 0.0, 1.0], ["crystal", "crystal", 1, Vector2(-15.6, -6.8), 1.5, 1.0],
	["curl", "curl", 0, Vector2(-3.7, -9.4), 0.4, 1.0], ["curl", "curl", 1, Vector2(-4.7, -8.7), 2.8, 1.0], ["curl", "curl", 0, Vector2(10.9, 8.4), 2.6, 1.15], ["curl", "curl", 1, Vector2(4.9, -16.2), 0.2, 1.1],
	["egg", "egg_b", 0, Vector2(3.6, 8.6), 0.0, 1.3], ["egg", "egg_a", 1, Vector2(-10.6, 5.2), 2.0, 1.4],
	["plates", "plates_a", 0, Vector2(-5.2, 5.0), 0.0, 1.3], ["plates", "plates_b", 0, Vector2(11.0, 1.2), 0.0, 1.4], ["plates", "plates_a", 1, Vector2(10.2, -15.0), 0.0, 1.4],
	["pipes", "pipes_a", 0, Vector2(6.6, 11.0), 0.5, 1.35], ["pipes", "pipes_b", 0, Vector2(-11.2, -7.2), 0.5, 1.4],
	["pillow", "pillow_a", 0, Vector2(-1.8, 13.0), 0.5, 1.2], ["pillow", "pillow_b", 0, Vector2(-5.4, -6.8), 1.5, 1.3],
]

## Wszystko, co stoi na płaskim: {kind, at, radius, node, solid}. Na wzgórzach są tylko widoki z daleka.
var items: Array[Dictionary] = []
var hill_count := 0

var _near := {}
var _far := {}
var _grid := ScatterGrid.new(8.0)
var _terrain: TerrainRing
var _edge: Callable  # odległość od ścieżki (FarmLook.path_edge)


## `edge`: funkcja miejsce -> metry od brzegu ścieżki; `water`: środki stawów.
func build(edge: Callable, water: Array[Vector2], terrain: TerrainRing) -> void:
	_edge = edge
	_terrain = terrain
	for spot: Array in PLACES + LAYOUT_GLADES:
		_grid.add(spot[0].x, spot[0].y, spot[1])
	for w in water:
		_grid.add(w.x, w.y, 5.0)
	for e: Array in HOME:
		_put(e[0], e[1], e[2], e[3], e[4], e[5])
		_grid.add(e[3].x, e[3].y, 2.6 if e[0] in TREES else 1.2)
	var rng := RandomNumberGenerator.new()
	rng.seed = LAYOUT
	_groves(rng)
	_hills(rng)
	_near.clear()
	_far.clear()


## Chowa to, co stoi na rzeczach gracza. `things`: Vector3(x, z, promień). `taken`: mapa zajętych pól FarmLook.
## Zwraca true, gdy zniknęło drzewo albo skała (zmienia się mapa trawy).
func make_room(things: Array[Vector3], taken: Dictionary) -> bool:
	var changed := false
	for item in items:
		var node := item["node"] as Node3D
		var at: Vector2 = item["at"]
		if not item["solid"]:
			node.visible = not _is_taken(taken, at)
		elif node.visible:
			for t in things:
				if Vector2(t.x, t.y).distance_to(at) < t.z + float(item["radius"]):
					node.visible = false
					node.process_mode = Node.PROCESS_MODE_DISABLED  # znika też z fizyki
					changed = true
					break
	return changed


## Pola siatki pod pniami i skałami: tam nie rośnie trawa.
func rooted_cells() -> Dictionary:
	var out := {}
	for item in items:
		if not item["solid"] or not (item["node"] as Node3D).visible:
			continue
		var at: Vector2 = item["at"]
		var r: float = item["radius"]
		for x in range(floori(at.x - r), floori(at.x + r) + 1):
			for y in range(floori(at.y - r), floori(at.y + r) + 1):
				if (Vector2(x, y) + Vector2(0.5, 0.5)).distance_to(at) < r + 0.25:
					out[Vector2i(x, y)] = true
	return out


func _is_taken(taken: Dictionary, at: Vector2) -> bool:
	return taken.has(Farm.cell_of(Vector3(at.x, 0, at.y)))


# --- Rozstawienie -----------------------------------------------------------------

## Gaje: każdy ma jeden główny gatunek i kolor, na skraju skała i trochę małej flory.
func _groves(rng: RandomNumberGenerator) -> void:
	var groves: Array[Vector2] = []
	var tries := 0
	while groves.size() < 78 and tries < 6000:
		tries += 1
		var c := Vector2(rng.randf_range(-184, 184), rng.randf_range(-184, 184))
		if c.length() < HOME_CLEAR + 4.0 or groves.any(func(g: Vector2) -> bool: return g.distance_to(c) < 27.0):
			continue
		groves.append(c)
		var pick := groves.size() % 13
		var kind: String = "tree" if pick < 8 else ("cap" if pick < 10 else ("coral" if pick < 12 else "jelly"))
		var leaf := groves.size() / 2
		var number: int = {"tree": rng.randi_range(6, 9), "cap": rng.randi_range(4, 6), "coral": rng.randi_range(6, 9), "jelly": rng.randi_range(3, 4)}[kind]
		var gap: float = {"tree": 3.1, "cap": 2.8, "coral": 1.8, "jelly": 3.4}[kind]
		for i in number:
			for attempt in 12:
				var p := c + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * (3.0 + number * 1.25)
				if _fits(p, gap, 2.0):
					# W gaju jedno drzewo ma drugi kolor.
					var palette: String = LEAF[(leaf + (1 if i == number - 1 else 0)) % 3] if kind == "tree" else kind
					_scatter(rng, kind, palette, p, gap, rng.randf_range(0.9, 1.3))
					break
		for i in rng.randi_range(1, 2):
			var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(9.0, 14.0)
			var stone: String = ["boulder", "boulder", "boulder", "pillar", "crystal"][rng.randi() % 5]
			if _fits(p, 2.0, 2.0):
				_scatter(rng, stone, stone, p, 2.0, rng.randf_range(0.9, 1.6))
		var plant: String = SMALL[rng.randi() % SMALL.size()]
		for i in rng.randi_range(4, 7):
			var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(4.0, 13.0)
			var palette := plant if plant == "curl" else plant + ["_a", "_b"][rng.randi() % 2] as String
			if _fits(p, 0.8, 1.0):
				_scatter(rng, plant, palette, p, 0.8, rng.randf_range(0.9, 1.4))


func _fits(p: Vector2, gap: float, from_path: float) -> bool:
	return maxf(absf(p.x), absf(p.y)) < 188.0 and p.length() > HOME_CLEAR and _grid.is_free(p.x, p.y, gap) and float(_edge.call(p)) > from_path


func _scatter(rng: RandomNumberGenerator, kind: String, palette: String, p: Vector2, gap: float, size: float) -> void:
	_put(kind, palette, rng.randi() % int(LandFlora.VARIANTS[kind]), p, rng.randf() * TAU, size)
	_grid.add(p.x, p.y, gap)


func _put(kind: String, palette: String, variant: int, at: Vector2, yaw: float, size: float) -> void:
	var solid := LandFlora.is_solid(kind)
	if _is_open(at, solid):
		return
	var node: Node3D = StaticBody3D.new() if solid else Node3D.new()
	node.name = "%s%d" % [kind.capitalize(), items.size()]
	node.position = Vector3(at.x, _terrain.height_at(at.x, at.y), at.y)  # w rogach doliny teren się podnosi
	node.rotation.y = yaw
	if solid:
		(node as StaticBody3D).collision_mask = 0
		node.add_to_group("obstacle")
		LandFlora.add_shapes(node as StaticBody3D, kind, variant, size)
	LandFlora.place(node, kind, variant, _material(kind, palette, false), _material(kind, palette, true), Transform3D(Basis.from_scale(Vector3.ONE * size)))
	add_child(node)
	items.append({"kind": kind, "at": at, "radius": float(LandFlora.FOOTPRINT[kind]) * size, "node": node, "solid": solid})


## Miejsca bez drzew i flory: jezioro z brzegiem, widok od domu na wodę i polany.
func _is_open(at: Vector2, solid: bool) -> bool:
	if LakeShape.from_water(at) < (4.0 if solid else 13.0):
		return true
	if at.y > 26.0 and at.y < 74.0 and absf(at.x - 3.0) < 10.0 + (at.y - 26.0) * 0.3:
		return true
	return GLADES.any(func(g: Array) -> bool: return at.distance_to(g[0]) < float(g[1]))


## Za ścianą doliny: tylko najprostsze wersje, bez cienia i kolizji.
func _hills(rng: RandomNumberGenerator) -> void:
	var root := Node3D.new()
	root.name = "Hills"
	add_child(root)
	var tries := 0
	while hill_count < 170 and tries < 8000:
		tries += 1
		var p := Vector2(rng.randf_range(-300, 300), rng.randf_range(-300, 300))
		if maxf(absf(p.x), absf(p.y)) < 208.0 or sin(p.x * 0.05) * cos(p.y * 0.043) < 0.0 or not _grid.is_free(p.x, p.y, 4.5):
			continue
		_grid.add(p.x, p.y, 4.5)
		var kind := "tree" if hill_count % 6 else "jelly"
		var palette: String = LEAF[int(absf(p.x) / 60.0) % 3] if kind == "tree" else kind
		var mi := MeshInstance3D.new()
		mi.mesh = LandFlora.mesh(kind, rng.randi() % int(LandFlora.VARIANTS[kind]), 2)
		mi.material_override = _material(kind, palette, true)
		mi.position = Vector3(p.x, _terrain.height_at(p.x, p.y) - 0.4, p.y)
		mi.rotation.y = rng.randf() * TAU
		mi.scale = Vector3.ONE * rng.randf_range(1.1, 1.6)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 300.0
		root.add_child(mi)
		hill_count += 1


func _material(kind: String, palette: String, far: bool) -> ShaderMaterial:
	var cache := _far if far else _near
	if not cache.has(palette):
		cache[palette] = LandFlora.material(kind, PALETTES[palette], far)
	return cache[palette]

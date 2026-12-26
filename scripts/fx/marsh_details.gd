class_name MarshDetails
extends Node3D
## Roślinność i drzewa Bagien Mgieł (wersja testowa), rozsiewane wg wysokości terenu względem wody:
##   sucho (kępy): kępy turzycy, bursztynowe dzwonki (Honeybell), wierzby Weeping Mire,
##   płycizna: trzciny i pałki, czarne pnie Blackroot z "kolanami" wystającymi z wody, kłody na brzegu,
##   średnia głębokość: lilie wodne (na powierzchni wody),
##   Kościany Kurhan: wrzosy, sucha złota trawa, drobne kości.
## Rysowane przez MultiMesh w kawałkach mapy (znikają za mgłą). Pnie, wierzby i kłody mają kolizję.
## Ruch (kołysanie, zwisanie pasm, lilie na wodzie) robi shader (MarshProps).

@export var terrain_path: NodePath
@export var chunk_size := 48.0

## Rozsiew w kępach: [model, kępy, sztuk w kępie (min, max), promień kępy, skala (min, max), wysokość terenu (min, max),
##   gdzie: "ground" = na ziemi, "water" = na powierzchni wody, "barrow" = tylko na kurhanie]
const SCATTER := [
	["tussock_a", 950, Vector2i(1, 4), 3.0, Vector2(0.7, 1.4), Vector2(0.05, 3.0), "ground"],
	["tussock_b", 380, Vector2i(1, 3), 2.5, Vector2(0.7, 1.3), Vector2(0.05, 3.0), "ground"],
	["honeybell", 240, Vector2i(1, 2), 2.0, Vector2(0.8, 1.3), Vector2(0.06, 3.0), "ground"],
	["reeds", 700, Vector2i(1, 4), 4.0, Vector2(0.8, 1.25), Vector2(-0.65, 0.03), "water"],
	["lily_a", 280, Vector2i(1, 2), 3.0, Vector2(0.7, 1.3), Vector2(-1.8, -0.3), "water"],
	["lily_b", 220, Vector2i(1, 2), 3.0, Vector2(0.7, 1.3), Vector2(-1.8, -0.3), "water"],
	["heather_a", 200, Vector2i(1, 3), 2.5, Vector2(0.9, 1.5), Vector2(0.6, 30.0), "barrow"],
	["heather_b", 120, Vector2i(1, 3), 2.5, Vector2(0.9, 1.5), Vector2(0.6, 30.0), "barrow"],
	["tussock_dry", 220, Vector2i(1, 3), 2.5, Vector2(0.7, 1.3), Vector2(0.6, 30.0), "barrow"],
	["bone_small", 45, Vector2i(1, 1), 0.0, Vector2(0.7, 1.4), Vector2(0.6, 30.0), "barrow"],
]
## Rozsiew w nowym wyglądzie (MarshFlora): łąki z szerokich kęp zamiast pojedynczych igieł. Gęste pałki tylko w łęgach pijawek,
## żeby dalej było wiadomo, gdzie one są.
const SCATTER_NEW := [
	["m_reeds_safe", 90, Vector2i(1, 2), 2.5, Vector2(0.8, 1.2), Vector2(-0.65, 0.03), "water"],
	["m_lily", 200, Vector2i(1, 2), 3.0, Vector2(0.7, 1.25), Vector2(-1.8, -0.3), "water"],
	["m_curl", 200, Vector2i(1, 1), 0.0, Vector2(0.75, 1.3), Vector2(0.03, 3.0), "ground"],
	["m_grass_dry", 60, Vector2i(7, 13), 1.7, Vector2(0.8, 1.4), Vector2(0.6, 30.0), "barrow"],
	["m_bell", 25, Vector2i(1, 2), 1.5, Vector2(0.7, 1.1), Vector2(0.6, 30.0), "barrow"],
	["m_bone", 45, Vector2i(1, 1), 0.0, Vector2(0.7, 1.4), Vector2(0.6, 30.0), "barrow"],
]
## Trawa i kwiaty rosną w zwartych grupach przy brzegach i pniach, a środek polan i drogi zostają puste:
## liczba grup, kęp w grupie (min, max), jaka część grup leży na brzegu wody.
const MEADOWS := 560
const MEADOW_SIZE := Vector2i(18, 32)
const MEADOW_BANK := 0.5
## Wielkie rośliny, do 5 razy wyższe od farmera, pojedynczo: [model, liczba, skala (min, max), wysokość terenu (min, max),
##   promień kolizji (0 = można przejść), wolne miejsce dookoła]
const GIANTS := [
	["m_bell_giant", 30, Vector2(0.8, 1.05), Vector2(0.08, 3.0), 0.5, 5.0],
	["m_curl_giant", 28, Vector2(0.75, 1.1), Vector2(-0.5, 0.6), 0.65, 4.0],
	["m_grass_giant", 130, Vector2(0.7, 1.15), Vector2(-0.1, 3.0), 0.0, 2.5],
]
## Nowe drzewa w miejscach starych: [nowy model, promień pnia na wysokości farmera].
const NEW_TREES := {"blackroot_a": ["m_root_s", 0.6], "blackroot_b": ["m_root_m", 1.0], "blackroot_c": ["m_root_l", 1.5], "gnarl": ["m_gnarl", 0.7],
	"weeper_a": ["m_weep_s", 1.0], "weeper_b": ["m_weep_l", 1.7]}
## Najmniejsze przejście między pniami (m). Drzewo, które by je zwęziło, znika; większe mają pierwszeństwo.
const TREE_GAP := 2.2
const STILTS := 12
## Krzewy: [model, liczba, skala (min, max), promień wolnego miejsca].
const BUSHES := [["m_fan", 70, Vector2(0.6, 1.05), 2.2], ["m_mound", 50, Vector2(0.5, 1.05), 4.2]]
## Drzewa (pojedynczo): [model, liczba, skala (min, max), wysokość terenu (min, max), promień pnia przy ziemi]
const TREES := [
	["blackroot_a", 120, Vector2(0.8, 1.3), Vector2(-0.7, 3.0), 0.55],
	["blackroot_b", 90, Vector2(0.8, 1.25), Vector2(-0.7, 3.0), 0.7],
	["blackroot_c", 50, Vector2(0.85, 1.2), Vector2(-0.6, 3.0), 0.85],
	["weeper_a", 26, Vector2(0.85, 1.2), Vector2(0.05, 3.0), 1.2],
	["weeper_b", 18, Vector2(0.85, 1.15), Vector2(0.05, 3.0), 1.4],
]
## Powykręcane martwe drzewa (sylwetki na tle blasku; z daleka prostsza siatka "gnarl_far").
const GNARLS := 150
const GNARL_NEAR := 50.0
const LOGS := 45
## Dodatkowe kępy trzcin i turzyc przy brzegach (postrzępiona linia brzegu): tyle prób, rosną tylko w plamach szumu.
const FRINGE := 26000
## Odległość, od której kawałek znika (m), wg modelu; reszta: VIEW_SMALL.
## Mgła zasłania wszystko dalej niż ok. 150 m, więc drzewa dalej nie są rysowane.
const VIEW := {"reeds": 75.0, "lily_a": 60.0, "lily_b": 60.0, "log_marsh": 110.0, "knees": 90.0,
	"blackroot_a": 160.0, "blackroot_b": 185.0, "blackroot_c": 210.0, "gnarl": GNARL_NEAR, "gnarl_far": 180.0, "weeper_a": 170.0, "weeper_b": 190.0,
	"heather_a": 45.0, "heather_b": 45.0, "tussock_dry": 50.0, "m_reeds": 80.0, "m_reeds_safe": 80.0, "m_curl": 90.0, "m_lily": 75.0,
	"m_root_s": 150.0, "m_root_m": 185.0, "m_root_l": 210.0, "m_gnarl": 180.0, "m_stilt": 230.0, "m_weep_s": 170.0, "m_weep_l": 200.0, "m_fan": 130.0, "m_mound": 140.0,
	"m_knees": 90.0, "m_log": 110.0, "m_grass_giant": 120.0, "m_reeds_giant": 130.0, "m_bell_giant": 170.0, "m_curl_giant": 170.0}
const VIEW_SMALL := 60.0
const NO_SHADOW := ["tussock_a", "tussock_b", "tussock_dry", "honeybell", "heather_a", "heather_b", "lily_a", "lily_b",
	"bone_small", "reeds", "gnarl_far", "m_grass", "m_grass_tall", "m_grass_dry", "m_bell", "m_lily", "m_reeds", "m_reeds_safe", "m_bone"]

var placed: Dictionary = {}  # model -> liczba sztuk (do testów)
## Pnie drzew: Vector4(x, y, z, promień) (np. żeby znajdźki nie wpadały w pień).
var trunks: Array[Vector4] = []

## Nowe kształty i rozsiew. Ustalane przy starcie poziomu: F5 przełącza tylko światło i materiały.
var new_shapes := LandLook.wants_new(&"marsh")

var _terrain: MarshTerrain
var _planned: Array[Dictionary] = []  # drzewa nowego wyglądu przed odsianiem
var _chunks: Dictionary = {}  # model -> {Vector2i: Array[Transform3D]}


func _ready() -> void:
	_terrain = get_node(terrain_path) as MarshTerrain
	var rng := RandomNumberGenerator.new()
	rng.seed = Seeds.derive(_terrain.level_seed, "marsh_details")
	_scatter_trees(rng)
	_scatter_logs(rng)
	_scatter_beds(rng)
	_scatter(rng)
	# osobne ziarno: reszta bagna zostaje tam, gdzie była
	var extra := RandomNumberGenerator.new()
	extra.seed = Seeds.derive(_terrain.level_seed, "marsh_silhouettes")
	_scatter_gnarls(extra)
	if new_shapes:
		_plant_new_trees()
		_scatter_stilts(extra)
		_scatter_bushes(extra)
		_scatter_giants(extra)
		_scatter_meadows(extra)
		_terrain.solids = trunks
	else:
		_scatter_fringe(extra)
	_build()


func _add(prop: String, t: Transform3D) -> void:
	if not _chunks.has(prop):
		_chunks[prop] = {}
	var key := Vector2i(floori(t.origin.x / chunk_size), floori(t.origin.z / chunk_size))
	var by_chunk: Dictionary = _chunks[prop]
	if not by_chunk.has(key):
		by_chunk[key] = []
	(by_chunk[key] as Array).append(t)
	placed[prop] = int(placed.get(prop, 0)) + 1


# --- Rozmieszczenie ----------------------------------------------------------

func _scatter(rng: RandomNumberGenerator) -> void:
	for row: Array in (SCATTER_NEW if new_shapes else SCATTER):
		var prop: String = row[0]
		var per: Vector2i = row[2]
		var spread: float = row[3]
		var scale_range: Vector2 = row[4]
		var hr: Vector2 = row[5]
		var where: String = row[6]
		for c in int(row[1]):
			var center := Vector3.INF
			if where == "barrow":
				center = _barrow_spot(rng)
			else:
				center = _terrain.random_spot(rng, hr.x, hr.y, 6.0, false)
			if center == Vector3.INF:
				continue
			for i in rng.randi_range(per.x, per.y):
				var a := rng.randf_range(0, TAU)
				var d := spread * sqrt(rng.randf())
				var x := center.x + cos(a) * d
				var z := center.z + sin(a) * d
				var h := _terrain.mesh_height_at(x, z)
				if h < hr.x or h > hr.y or _terrain.near_pad(x, z, 2.0) or _terrain.in_arena(x, z, 3.0):
					continue
				if _terrain.in_titan(x, z, 1.0) or _terrain.near_root(x, z, 0.3):
					continue
				if where == "barrow" and not _terrain.in_barrow(x, z, -3.0):
					continue
				if where != "barrow" and _terrain.in_barrow(x, z, 2.0):
					continue
				if prop == "m_reeds_safe" and _near_bed(Vector3(x, 0, z), 6.0):
					continue  # paciorki = brak pijawek
				if where != "water" and _terrain.slope_at(x, z) > 0.55:
					continue
				var s := rng.randf_range(scale_range.x, scale_range.y)
				var y := MarshTerrain.WATER_Y if where == "water" else h - 0.04
				var basis := Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3.ONE * s)
				if new_shapes and where == "barrow" and _on_nest(x, z):
					continue
				if prop == "m_bone":  # kość leży na zboczu, nie wbija się w nie końcem
					basis = Basis(Quaternion(Vector3.UP, _normal(x, z))) * basis
				_add(prop, Transform3D(basis, _terrain.global_transform * Vector3(x, y, z)))


## Miejsce gniazda Bonepickera (pierwszy wybór MarshExpedition.nest_point, po obu stronach szkieletu): bez kwiatów w środku.
func _on_nest(x: float, z: float) -> bool:
	if _terrain.spine.size() < 2:
		return false
	var s0: Vector2 = _terrain.spine[0]
	var s1: Vector2 = _terrain.spine[1]
	var off := (s1 - s0).normalized().orthogonal() * 9.0
	var mid := s0.lerp(s1, 0.42)
	return minf((mid + off).distance_to(Vector2(x, z)), (mid - off).distance_to(Vector2(x, z))) < 3.0


func _normal(x: float, z: float) -> Vector3:
	return Vector3(_terrain.mesh_height_at(x - 1.0, z) - _terrain.mesh_height_at(x + 1.0, z), 2.0,
		_terrain.mesh_height_at(x, z - 1.0) - _terrain.mesh_height_at(x, z + 1.0)).normalized()


## Łęgi pijawek: gęsta trzcina i lilie dookoła (gracz uczy się: gdzie trzcina, tam płycej, ale tam pijawki).
func _scatter_beds(rng: RandomNumberGenerator) -> void:
	for bed in _terrain.leech_beds:
		for i in (rng.randi_range(20, 28) if new_shapes else rng.randi_range(9, 14)):
			var a := rng.randf_range(0, TAU)
			var d := bed.z * rng.randf_range(0.7, 1.6)
			var x := bed.x + cos(a) * d
			var z := bed.y + sin(a) * d
			var h := _terrain.mesh_height_at(x, z)
			if h > 0.03 or h < -0.9 or _terrain.near_root(x, z, 0.3):
				continue
			var prop := "reeds" if h > -0.65 and rng.randf() < 0.75 else ("lily_a" if rng.randf() < 0.5 else "lily_b")
			if new_shapes:
				prop = "m_lily" if prop != "reeds" else ("m_reeds_giant" if i % 6 == 0 else "m_reeds")
			var basis := Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3.ONE * rng.randf_range(0.8, 1.25))
			_add(prop, Transform3D(basis, _terrain.global_transform * Vector3(x, MarshTerrain.WATER_Y, z)))


func _barrow_spot(rng: RandomNumberGenerator) -> Vector3:
	var b := _terrain.barrow
	for attempt in 30:
		var a := rng.randf_range(0, TAU)
		var d := b.z * 1.15 * sqrt(rng.randf())
		var x := b.x + cos(a) * d
		var z := b.y + sin(a) * d
		if _terrain.in_barrow(x, z, -3.0) and _terrain.mesh_height_at(x, z) > 0.6:
			return _terrain.surface_point(x, z)
	return Vector3.INF


func _scatter_trees(rng: RandomNumberGenerator) -> void:
	for row: Array in TREES:
		var prop: String = row[0]
		var scale_range: Vector2 = row[2]
		var hr: Vector2 = row[3]
		var radius: float = row[4]
		for i in int(row[1]):
			var p := _terrain.random_spot(rng, hr.x, hr.y, 10.0, false)
			if p == Vector3.INF or _near_trunk(p, radius + 2.5):
				continue
			if _terrain.in_titan(p.x, p.z, radius + 6.0) or _terrain.near_root(p.x, p.z, radius + 1.5):
				continue
			if _terrain.in_barrow(p.x, p.z, 4.0) or _terrain.in_arena(p.x, p.z, 8.0):
				continue
			var s := rng.randf_range(scale_range.x, scale_range.y)
			var basis := Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3.ONE * s)
			var h := _terrain.mesh_height_at(p.x, p.z)
			var at := Vector3(p.x, h - 0.05, p.z)
			var knees := h < 0.2 and prop.begins_with("blackroot")
			if new_shapes:
				# miejsce rezerwuje stary promień, dzięki temu reszta mapy losuje się tak samo
				_planned.append({"prop": prop, "basis": basis, "at": at, "r": radius * s, "s": s, "knees": knees})
				trunks.append(Vector4(p.x, at.y, p.z, radius * s))
				if knees:
					rng.randf_range(0, TAU)
					rng.randf_range(0.8, 1.3)
				continue
			_add(prop, Transform3D(basis, at))
			trunks.append(Vector4(p.x, at.y, p.z, radius * s))
			_add_trunk_collision(at, radius * s, 8.0 * s)
			# Pień w wodzie: wokół wystają "kolana".
			if knees:
				var kb := Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3.ONE * rng.randf_range(0.8, 1.3))
				_add("knees", Transform3D(kb, Vector3(p.x, MarshTerrain.WATER_Y, p.z)))


func _scatter_gnarls(rng: RandomNumberGenerator) -> void:
	for i in GNARLS:
		var p := _terrain.random_spot(rng, -0.7, 3.0, 12.0, false)
		if p == Vector3.INF or _near_trunk(p, 4.0):
			continue
		if _terrain.in_titan(p.x, p.z, 7.0) or _terrain.near_root(p.x, p.z, 2.0):
			continue
		if _terrain.in_barrow(p.x, p.z, 4.0) or _terrain.in_arena(p.x, p.z, 8.0):
			continue
		var s := rng.randf_range(0.8, 1.5)
		var at := Vector3(p.x, _terrain.mesh_height_at(p.x, p.z) - 0.1, p.z)
		var yaw := Basis(Vector3.UP, rng.randf_range(0, TAU))
		if new_shapes:
			var ns := remap(s, 0.8, 1.5, 0.6, 1.5)  # większa rozpiętość: ok. 5-12 m
			_planned.append({"prop": "gnarl", "basis": yaw.scaled(Vector3.ONE * ns), "at": at, "r": 0.7 * s, "s": ns, "knees": false})
			trunks.append(Vector4(p.x, at.y, p.z, 0.7 * s))
			continue
		var t := Transform3D(yaw.scaled(Vector3.ONE * s), at)
		_add("gnarl", t)
		_add("gnarl_far", t)
		trunks.append(Vector4(p.x, at.y, p.z, 0.7 * s))
		_add_trunk_collision(at, 0.6 * s, 7.0 * s)


## Nowe drzewa stają w miejscach starych, od największych. Zostają te, które nie zamykają przejścia.
func _plant_new_trees() -> void:
	for tree in _planned:
		if NEW_TREES.has(tree["prop"]):
			tree["r"] = float(NEW_TREES[tree["prop"]][1]) * float(tree["s"])
			tree["prop"] = NEW_TREES[tree["prop"]][0]
	_planned.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["r"] > b["r"])
	trunks.clear()
	for tree in _planned:
		var at: Vector3 = tree["at"]
		var r: float = tree["r"]
		if _near_trunk(at, r + TREE_GAP) or _root_within(at, r + 0.4) or _near_bed(at, r - 1.0):
			continue
		_add(tree["prop"], Transform3D(tree["basis"], at))
		_solid(at, r, 8.0 * float(tree["s"]))
		if tree["knees"]:
			var turn := Basis(Vector3.UP, at.x * 1.7).scaled(Vector3.ONE * clampf(r, 0.7, 1.7))
			_add("m_knees", Transform3D(turn, Vector3(at.x, MarshTerrain.WATER_Y, at.z)))


func _solid(at: Vector3, radius: float, height: float) -> void:
	trunks.append(Vector4(at.x, at.y, at.z, radius))
	_add_trunk_collision(at, radius, height)


## MarshTerrain.near_root() szuka korzeni tylko w swoim kwadracie mapy, więc duże koło sprawdzam w wielu punktach.
func _root_within(p: Vector3, room: float) -> bool:
	if _terrain.near_root(p.x, p.z, 1.0):
		return true
	var ring := room
	while ring > 0.0:
		var n := maxi(8, ceili(TAU * ring / 1.8))
		for i in n:
			var a := TAU * i / n
			if _terrain.near_root(p.x + cos(a) * ring, p.z + sin(a) * ring):
				return true
		ring -= 1.5
	return false


## Wolne miejsce na coś dużego: z dala od lądowiska, areny, kurhanu, łęgów, korzeni i innych pni.
func _open_spot(rng: RandomNumberGenerator, h_min: float, h_max: float, room: float, pad_clear := 14.0) -> Vector3:
	for attempt in 30:
		var p := _terrain.random_spot(rng, h_min, h_max, pad_clear, false)
		if p == Vector3.INF or not (_near_trunk(p, room) or _terrain.in_titan(p.x, p.z, room + 3.0) or _root_within(p, room)
				or _terrain.in_arena(p.x, p.z, room + 6.0) or _terrain.in_barrow(p.x, p.z, room) or _near_bed(p, room - 1.0)):
			return p
	return Vector3.INF


## Drzewa na szczudłach: kolizję mają stopy i pień wysoko w górze, środek jest otwarty.
func _scatter_stilts(rng: RandomNumberGenerator) -> void:
	for i in STILTS:
		var p := _open_spot(rng, -0.3, 3.0, 10.5, 22.0)
		if p == Vector3.INF:
			continue
		var s := rng.randf_range(0.85, 1.1)
		var turn := Basis(Vector3.UP, rng.randf_range(0, TAU))
		var at := Vector3(p.x, _terrain.mesh_height_at(p.x, p.z) - 0.1, p.z)
		_add("m_stilt", Transform3D(turn.scaled(Vector3.ONE * s), at))
		for foot: Vector2 in MarshFlora.STILT_FEET:
			_solid(at + turn * Vector3(cos(foot.x), 0, sin(foot.x)) * foot.y * s, 0.85 * s, 4.5 * s)
		_add_trunk_collision(at + Vector3(0, MarshFlora.STILT_H * 0.3 * s, 0), 1.6 * s, MarshFlora.STILT_H * 0.5 * s)


func _scatter_bushes(rng: RandomNumberGenerator) -> void:
	for row: Array in BUSHES:
		for i in int(row[1]):
			var s := rng.randf_range(row[2].x, row[2].y)
			var p := _open_spot(rng, 0.05, 3.0, float(row[3]) * s + 2.0, 22.0)
			if p == Vector3.INF or _terrain.slope_at(p.x, p.z) > 0.35:
				continue
			var turn := Basis(Vector3.UP, rng.randf_range(0, TAU))
			var at := Vector3(p.x, _terrain.mesh_height_at(p.x, p.z) - 0.1, p.z)
			_add(row[0], Transform3D(turn.scaled(Vector3.ONE * s), at))
			if row[0] == "m_fan":
				_solid(at, 0.5 * s, 3.0 * s)
				continue
			for pad: Array in MarshFlora.MOUND_PADS.slice(0, 2):
				var c: Vector3 = (pad[0] as Vector3) * MarshFlora.MOUND_H * s
				_solid(at + turn * Vector3(c.x, 0, c.z), float(pad[1]) * MarshFlora.MOUND_H * s * 0.88, 1.0 + c.y + float(pad[2]) * MarshFlora.MOUND_H * s * 0.8)


## Wielkie rośliny stoją z dala od lądowiska, areny, kurhanu, korzeni i siebie nawzajem.
func _scatter_giants(rng: RandomNumberGenerator) -> void:
	for row: Array in GIANTS:
		var prop: String = row[0]
		var radius: float = row[4]
		var room: float = row[5]
		for i in int(row[1]):
			var p := Vector3.INF
			for attempt in 12:
				p = _terrain.random_spot(rng, row[3].x, row[3].y, 14.0, false)
				if p == Vector3.INF or not (_near_trunk(p, room) or _terrain.in_titan(p.x, p.z, 7.0) or _root_within(p, room)
						or _terrain.in_arena(p.x, p.z, 9.0) or _near_bed(p, 2.0)):
					break
				p = Vector3.INF
			if p == Vector3.INF:
				continue
			var s := rng.randf_range(row[2].x, row[2].y)
			var at := Vector3(p.x, _terrain.mesh_height_at(p.x, p.z) - 0.05, p.z)
			_add(prop, Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3.ONE * s), at))
			if radius > 0.0:
				trunks.append(Vector4(p.x, at.y, p.z, radius * s))
				_add_trunk_collision(at, radius * s, 8.0 * s)


## Łęg pijawek musi zostać czytelny: gęste pałki, nic wielkiego przed nimi.
func _near_bed(p: Vector3, margin: float) -> bool:
	for bed in _terrain.leech_beds:
		if Vector2(p.x - bed.x, p.z - bed.y).length() < bed.z + margin:
			return true
	return false


## Grupa na brzegu ciągnie się wzdłuż linii wody, grupa przy pniu otacza go z jednej strony. W środku duże kępy,
## na zewnątrz małe, kwiaty na skraju co drugiej grupy.
func _scatter_meadows(rng: RandomNumberGenerator) -> void:
	for i in MEADOWS:
		var bank := rng.randf() < MEADOW_BANK or trunks.is_empty()
		var center := Vector3.INF
		var along := Vector2.RIGHT
		var from := 0.0  # kąt i odległość od pnia
		var edge := 0.0
		if bank:
			center = _terrain.random_spot(rng, 0.07, 0.3, 6.0, false)
			if center == Vector3.INF:
				continue
			var slope := Vector2(_terrain.mesh_height_at(center.x + 1.0, center.z) - _terrain.mesh_height_at(center.x - 1.0, center.z),
				_terrain.mesh_height_at(center.x, center.z + 1.0) - _terrain.mesh_height_at(center.x, center.z - 1.0))
			along = slope.orthogonal().normalized() if slope.length() > 0.02 else Vector2.RIGHT.rotated(rng.randf_range(0, TAU))
		else:
			var trunk := trunks[rng.randi() % trunks.size()]
			center = Vector3(trunk.x, 0, trunk.z)
			from = rng.randf_range(0, TAU)
			edge = trunk.w + 0.25
		var bells := rng.randi_range(2, 5) if i % 2 == 0 else 0
		var n := rng.randi_range(MEADOW_SIZE.x, MEADOW_SIZE.y)
		for k in n + bells:
			var out := absf(rng.randfn(0.0, 0.5)) if k < n else rng.randf_range(0.8, 1.1)  # 0 = środek grupy
			out = minf(out, 1.3)
			var q := Vector2(center.x, center.z)
			if bank:
				var a := rng.randf_range(0, TAU)
				q += (along * cos(a) * 3.4 + along.orthogonal() * sin(a) * 1.2) * out
			else:
				q += Vector2.from_angle(from + rng.randf_range(-1.1, 1.1)) * (edge + out * 2.0)
			var h := _terrain.mesh_height_at(q.x, q.y)
			if h < 0.05 or h > 3.0 or not _grass_ok(q.x, q.y):
				continue
			var prop := "m_bell" if k >= n else ("m_grass_tall" if out < 0.45 and rng.randf() < 0.5 else "m_grass")
			var s := rng.randf_range(0.85, 1.3) if k >= n else lerpf(1.4, 0.75, minf(out, 1.0)) * rng.randf_range(0.85, 1.15)
			_add(prop, Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3.ONE * s), _terrain.global_transform * Vector3(q.x, h - 0.04, q.y)))


func _grass_ok(x: float, z: float) -> bool:
	return not (_terrain.near_pad(x, z, 2.0) or _terrain.in_arena(x, z, 3.0) or _terrain.in_titan(x, z, 1.0) or _terrain.near_root(x, z, 0.3)
		or _terrain.in_barrow(x, z, 2.0) or _terrain.slope_at(x, z) > 0.55)


## Trzciny (w płyciźnie) i turzyce (na brzegu) w plamach szumu, gęsto przy samej linii wody.
func _scatter_fringe(rng: RandomNumberGenerator) -> void:
	var clump := FastNoiseLite.new()
	clump.seed = rng.randi()
	clump.frequency = 0.11
	var half := _terrain.half_size
	for i in FRINGE:
		var x := rng.randf_range(-half, half)
		var z := rng.randf_range(-half, half)
		if clump.get_noise_2d(x, z) < 0.1 + rng.randf_range(-0.12, 0.12):
			continue
		var h := _terrain.mesh_height_at(x, z)
		if h < -0.35 or h > 0.45 or _terrain.near_pad(x, z, 2.0) or _terrain.in_arena(x, z, 3.0):
			continue
		if _terrain.in_titan(x, z, 1.0) or _terrain.near_root(x, z, 0.3) or _terrain.in_barrow(x, z, 2.0):
			continue
		var water := h < 0.03
		var prop := "reeds" if water else ("tussock_a" if rng.randf() < 0.6 else "tussock_b")
		var basis := Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3.ONE * rng.randf_range(0.7, 1.4))
		_add(prop, Transform3D(basis, _terrain.global_transform * Vector3(x, MarshTerrain.WATER_Y if water else h - 0.04, z)))


func _scatter_logs(rng: RandomNumberGenerator) -> void:
	for i in LOGS:
		var p := _terrain.random_spot(rng, -0.35, 0.35, 10.0, false)
		if p == Vector3.INF or _near_trunk(p, 4.5) or _terrain.in_barrow(p.x, p.z, 3.0):
			continue
		if _terrain.near_root(p.x, p.z, 4.0):
			continue
		var s := rng.randf_range(0.8, 1.3)
		var basis := Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3.ONE * s)
		var at := Vector3(p.x, maxf(_terrain.mesh_height_at(p.x, p.z), -0.25), p.z)
		_add("m_log" if new_shapes else "log_marsh", Transform3D(basis, at))
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var box := BoxShape3D.new()
		box.size = Vector3(7.0, 0.9, 1.0) * s
		var collision := CollisionShape3D.new()
		collision.shape = box
		collision.position = Vector3(0, 0.25 * s, 0)
		body.transform = Transform3D(basis.orthonormalized(), at)
		body.add_child(collision)
		add_child(body)


func _near_trunk(p: Vector3, r: float) -> bool:
	for t in trunks:
		if Vector2(p.x - t.x, p.z - t.z).length() < t.w + r:
			return true
	return false


func _add_trunk_collision(at: Vector3, radius: float, height: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cyl := CylinderShape3D.new()
	cyl.radius = radius
	cyl.height = height
	var collision := CollisionShape3D.new()
	collision.shape = cyl
	collision.position = Vector3(0, height * 0.5 - 1.0, 0)
	body.position = at
	body.add_child(collision)
	add_child(body)


# --- Budowa ------------------------------------------------------------------

func _build() -> void:
	for prop: String in _chunks:
		var by_chunk: Dictionary = _chunks[prop]
		for key: Vector2i in by_chunk:
			for part: Array in _variant_groups(prop, key, by_chunk[key]):
				var info := MarshProps.mesh(prop, part[0])
				var mesh := info[0] as Mesh
				if mesh == null:
					continue
				var local: Transform3D = info[1]
				var list: Array = part[1]
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.mesh = mesh
				mm.instance_count = list.size()
				for i in list.size():
					mm.set_instance_transform(i, (list[i] as Transform3D) * local)
				var mmi := MultiMeshInstance3D.new()
				mmi.name = "%s_%d_%d_v%d" % [prop, key.x, key.y, part[0]]
				mmi.multimesh = mm
				mmi.visibility_range_end = float(VIEW.get(prop, VIEW_SMALL))
				mmi.visibility_range_end_margin = 10.0
				if prop == "gnarl_far":
					mmi.visibility_range_begin = GNARL_NEAR
					mmi.visibility_range_begin_margin = 10.0
				# Miękkie znikanie (dither) zamiast nagłego "pyknięcia" na granicy widoczności.
				mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
				if prop in NO_SHADOW:
					mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(mmi)


## Egzemplarze kawałka mapy podzielone na warianty kształtu: generowane detale (DetailGen) dostają
## dwa warianty na kawałek (wybór zależy od kawałka, więc sąsiednie kawałki wyglądają inaczej),
## modele z Blendera mają jeden. Zwraca [[wariant, Array[Transform3D]], ...].
func _variant_groups(prop: String, key: Vector2i, list: Array) -> Array:
	if not DetailGen.has_kind(prop) and not MarshFlora.has_kind(prop):
		return [[0, list]]
	# bliska i daleka wersja drzewa muszą trafić na ten sam wariant
	var base := Seeds.derive(1, prop.trim_suffix("_far"), key.x * 7919 + key.y * 104729)
	var groups := {}
	for i in list.size():
		var v := (base + (i % 2) * 3) % DetailGen.VARIANTS
		if not groups.has(v):
			groups[v] = []
		(groups[v] as Array).append(list[i])
	var out := []
	for v: int in groups:
		out.append([v, groups[v]])
	return out

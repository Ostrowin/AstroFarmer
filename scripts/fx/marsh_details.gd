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
	"heather_a": 45.0, "heather_b": 45.0, "tussock_dry": 50.0}
const VIEW_SMALL := 60.0
const NO_SHADOW := ["tussock_a", "tussock_b", "tussock_dry", "honeybell", "heather_a", "heather_b", "lily_a", "lily_b",
	"bone_small", "reeds", "gnarl_far"]

var placed: Dictionary = {}  # model -> liczba sztuk (do testów)
## Pnie drzew: Vector4(x, y, z, promień) (np. żeby znajdźki nie wpadały w pień).
var trunks: Array[Vector4] = []

var _terrain: MarshTerrain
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
	for row: Array in SCATTER:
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
				if where != "water" and _terrain.slope_at(x, z) > 0.55:
					continue
				var s := rng.randf_range(scale_range.x, scale_range.y)
				var y := MarshTerrain.WATER_Y if where == "water" else h - 0.04
				var basis := Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3.ONE * s)
				_add(prop, Transform3D(basis, _terrain.global_transform * Vector3(x, y, z)))


## Łęgi pijawek: gęsta trzcina i lilie dookoła (gracz uczy się: gdzie trzcina, tam płycej, ale tam pijawki).
func _scatter_beds(rng: RandomNumberGenerator) -> void:
	for bed in _terrain.leech_beds:
		for i in rng.randi_range(9, 14):
			var a := rng.randf_range(0, TAU)
			var d := bed.z * rng.randf_range(0.7, 1.6)
			var x := bed.x + cos(a) * d
			var z := bed.y + sin(a) * d
			var h := _terrain.mesh_height_at(x, z)
			if h > 0.03 or h < -0.9 or _terrain.near_root(x, z, 0.3):
				continue
			var prop := "reeds" if h > -0.65 and rng.randf() < 0.75 else ("lily_a" if rng.randf() < 0.5 else "lily_b")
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
			_add(prop, Transform3D(basis, at))
			trunks.append(Vector4(p.x, at.y, p.z, radius * s))
			_add_trunk_collision(at, radius * s, 8.0 * s)
			# Pień w wodzie: wokół wystają "kolana".
			if h < 0.2 and prop.begins_with("blackroot"):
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
		var t := Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3.ONE * s), at)
		_add("gnarl", t)
		_add("gnarl_far", t)
		trunks.append(Vector4(p.x, at.y, p.z, 0.7 * s))
		_add_trunk_collision(at, 0.6 * s, 7.0 * s)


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
		_add("log_marsh", Transform3D(basis, at))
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
	if not DetailGen.has_kind(prop):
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

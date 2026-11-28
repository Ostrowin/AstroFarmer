class_name ProcGen
extends RefCounted
## Wspólny szkielet generatorów obiektów z ziarna.
## Rodzaj obiektu (StringName) wskazuje generator:
##   drzewa i krzewy -> AlienTree (np. &"lanternwood", &"puffbush"),
##   skały           -> RockGen (&"boulder", &"spire", &"crystal_cluster"),
##   grzyby          -> MushroomGen (&"cap_tree"),
##   góry (tło)      -> MountainGen (&"mount_terrace", &"mount_ridge", &"mount_arch", &"mount_shell").
## Każdy generator ma: has_kind(kind), generate(kind, seed) -> GenMeshes, material(klucz), VERSION.
## Wynik trafia do user://gen_cache (klucz: rodzaj, ziarno, wersja generatora); stare wersje
## i nadmiar plików są sprzątane, bo wszystko da się odtworzyć z ziarna.

const CACHE_DIR := "user://gen_cache"
## Ile plików trzymać w pamięci podręcznej (najstarsze idą pierwsze).
const MAX_FILES := 600

static var _cleaned := false
## Wczytane obiekty i materiały w pamięci (tysiące krzaków nie pytają dysku po tysiąc razy).
static var _loaded := {}
static var _mat_cache := {}


static func has_kind(kind: StringName) -> bool:
	return AlienTree.has_species(kind) or RockGen.has_kind(kind) or MushroomGen.has_kind(kind) or MountainGen.has_kind(kind)


static func kinds() -> Array:
	return AlienTree.species_list() + RockGen.KINDS + MushroomGen.KINDS + MountainGen.KINDS


## Obiekt bez pamięci podręcznej (laboratorium, testy).
static func generate(kind: StringName, seed: int) -> GenMeshes:
	if AlienTree.has_species(kind):
		return AlienTree.generate(kind, seed)
	if RockGen.has_kind(kind):
		return RockGen.generate(kind, seed)
	if MushroomGen.has_kind(kind):
		return MushroomGen.generate(kind, seed)
	if MountainGen.has_kind(kind):
		return MountainGen.generate(kind, seed)
	push_error("ProcGen: nieznany rodzaj %s" % kind)
	return GenMeshes.new()


static func version(kind: StringName) -> int:
	if AlienTree.has_species(kind):
		return AlienTree.VERSION
	if RockGen.has_kind(kind):
		return RockGen.VERSION
	if MountainGen.has_kind(kind):
		return MountainGen.VERSION
	return MushroomGen.VERSION


## Obiekt z pamięci podręcznej na dysku (pierwsze użycie generuje i zapisuje).
static func cached_meshes(kind: StringName, seed: int) -> GenMeshes:
	var path := "%s/%s_%d_v%d.res" % [CACHE_DIR, kind, seed, version(kind)]
	if _loaded.has(path):
		return _loaded[path]
	_clean_once()
	var m: GenMeshes = null
	if FileAccess.file_exists(path):
		m = ResourceLoader.load(path) as GenMeshes
	if m == null:
		m = generate(kind, seed)
		DirAccess.make_dir_recursive_absolute(CACHE_DIR)
		ResourceSaver.save(m, path)
	_loaded[path] = m
	return m


## Gotowy węzeł z poziomami szczegółów (patrz GenMeshes.instantiate).
## `tiers` = 2: bez średniego poziomu (drobne obiekty, np. krzaki: mniej węzłów).
static func cached(kind: StringName, seed: int, near := 0.0, far := 0.0, mid := 0.0, tiers := 3) -> Node3D:
	return cached_meshes(kind, seed).instantiate(near, far, mid, tiers)


## Materiał po kluczu "<generator>/<rodzaj>/<część>".
static func material(key: String) -> Material:
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m: Material = null
	match key.get_slice("/", 0):
		"tree":
			m = AlienTree.material(key)
		"rock":
			m = RockGen.material(key)
		"mush":
			m = MushroomGen.material(key)
		"mountain":
			m = MountainGen.material(key)
	_mat_cache[key] = m
	return m


## Noc 0..1 dla wszystkich generatorów (woła DayNight).
static func set_night(value: float) -> void:
	AlienTree.set_night(value)
	RockGen.set_night(value)
	MushroomGen.set_night(value)
	MountainGen.set_night(value)


## Sprzątanie: pliki nieaktualnych wersji, nadmiar ponad MAX_FILES (najstarsze),
## i całą starą pamięć drzew (user://tree_cache).
static func _clean_once() -> void:
	if _cleaned:
		return
	_cleaned = true
	var keep: Array[Dictionary] = []
	for f in DirAccess.get_files_at(CACHE_DIR):
		var path := CACHE_DIR + "/" + f
		var v_at := f.rfind("_v")
		var kind_name := StringName(f.substr(0, f.rfind("_", v_at - 1)))
		var ok := v_at > 0 and has_kind(kind_name) and f.substr(v_at + 2).trim_suffix(".res") == str(version(kind_name))
		if not ok:
			DirAccess.remove_absolute(path)
		else:
			keep.append({"path": path, "time": FileAccess.get_modified_time(path)})
	if keep.size() > MAX_FILES:
		keep.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["time"] < b["time"])
		for i in keep.size() - MAX_FILES:
			DirAccess.remove_absolute(keep[i]["path"])
	# Stara pamięć TreeGenerator: żadna scena już jej nie używa (zostałaby tylko z wielu GB śmieci).
	var old := "user://tree_cache"
	for f in DirAccess.get_files_at(old):
		DirAccess.remove_absolute(old + "/" + f)

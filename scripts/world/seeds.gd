class_name Seeds
extends RefCounted
## Hierarchia ziaren: jedno ziarno świata, z którego wynika wszystko inne.
##   świat:   GameState.world_seed (losowane przy nowej grze, zapisane w grze)
##   poziom:  baza = derive(świat, "valley"); wyprawa = derive(ziarno wyprawy, biom),
##            gdzie ziarno wyprawy = derive(świat, "run", numer wyprawy)
##   system:  derive(poziom, "trees"), derive(poziom, "terrain"), ...
##   obiekt:  derive(system, "", indeks)
## Każde ziarno to hasz nazwy, a nie kolejne losowanie z jednego RNG, więc dodanie nowego
## systemu albo obiektu nie przesuwa układu pozostałych. To samo ziarno świata = ten sam świat.


## Ziarno dziecka: hasz ziarna rodzica, nazwy i indeksu. Zawsze dodatnie i różne od zera.
static func derive(parent: int, key: String, index := 0) -> int:
	var h := _mix32((parent & 0xFFFFFFFF) ^ 0x9E3779B9)
	h = _mix32(h ^ (key.hash() & 0xFFFFFFFF))
	h = _mix32(h ^ ((index * 668265263) & 0xFFFFFFFF))
	h = _mix32(h ^ ((parent >> 32) & 0xFFFFFFFF))
	var out := h & 0x7FFFFFFF
	return out if out != 0 else 1


## Ziarno bieżącego poziomu: trwająca wyprawa albo baza.
static func level() -> int:
	var gs := _game_state()
	if gs == null:
		return derive(1, "valley")
	var run: RunState = gs.get("run")
	if run != null:
		return derive(run.seed, String(run.biome))
	return derive(int(gs.get("world_seed")), "valley")


## Ziarno świata (1, gdy GameState nie działa, np. w skryptach narzędziowych).
static func world() -> int:
	var gs := _game_state()
	return int(gs.get("world_seed")) if gs else 1


## GameState szukany w czasie działania (w skryptach --script autoloady nie są znane przy kompilacji).
static func _game_state() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("GameState") if tree else null


## Ziarno systemu poziomu (np. "trees", "critters").
static func system(key: String, index := 0) -> int:
	return derive(level(), key, index)


## Nowe, losowe ziarno świata (nowa gra).
static func random_world() -> int:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return maxi(1, rng.randi() & 0x7FFFFFFF)


## Mnożenie 32-bitowe bez przepełnienia int64 (dzielone na połówki).
static func _mul32(a: int, b: int) -> int:
	return (a * (b & 0xFFFF) + (((a * (b >> 16)) & 0xFFFF) << 16)) & 0xFFFFFFFF


## Mieszanie bitów (finalizer MurmurHash3).
static func _mix32(h: int) -> int:
	h &= 0xFFFFFFFF
	h ^= h >> 16
	h = _mul32(h, 0x85EBCA6B)
	h ^= h >> 13
	h = _mul32(h, 0xC2B2AE35)
	h ^= h >> 16
	return h

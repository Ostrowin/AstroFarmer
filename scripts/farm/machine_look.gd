extends RefCounted
## Nowy wygląd rzeczy stawianych przez gracza (docs/Farma_nowy_styl_plan.md, krok 9): dron, dok, Mushroom Log, Rice Paddy.
## Włącza go FarmLook, tak samo jak CropLook uprawy. Stare modele zostają pod przełącznikiem.
## Siatki z tools/farm_models/build.gd (kształty w tools/farm_models/machines.gd), kolory z LandFlora.material.
## Wspólny przepis dla późniejszych maszyn: kremowy kadłub ze złotą obręczą, morskie nogi, żywa część pracuje, jedna lampa.

const LIBRARY := "res://art/models/machines/farm_machines.scn"
const IDS: Array[String] = ["drone", "dock", "log", "paddy"]
const WATER := preload("res://art/materials/land_water.gdshader")
## Części: 0 kadłub albo kora, 1 złoto, 2 morski, 3 fiolet, 4 zasób, 5 lampa albo mech.
const MACHINE := [["c4b8d8", "fff8ec"], ["ff8a24", "ffc53a"], ["1a7a88", "3cc8c0"], ["6a40c8", "b888ff"], ["080e2c", "7ae4ff"], ["ff7a2c", "ffd860"]]
const PALETTES := {
	"drone": MACHINE,
	"dock": MACHINE,
	"log": [["4c2a5c", "a86a98"], ["ff8a24", "ffc53a"], ["1a7a88", "3cc8c0"], ["d8a888", "fff0d8"], ["e0482c", "ffa04c"], ["2cb094", "60e8b0"]],
	"paddy": [["a8809c", "ecccd8"], ["ff8a24", "ffc53a"], ["1a8a78", "4fdcb0"], ["48496a", "9898b4"], ["1c7f9a", "4cd0d0"], ["2cb094", "60e8b0"]],
}

static var active := false

static var _library: Node3D
static var _mats := {}


## Model gotowy do wstawienia; ruchome części to jego dzieci o stałych nazwach (Rotor0-3, TankWater, Mushroom0-2, Rice0-2).
static func build(id: String) -> Node3D:
	if _library == null:
		_library = (load(LIBRARY) as PackedScene).instantiate() as Node3D
	var out := _library.get_node(id).duplicate() as Node3D
	out.name = "FarmModel"
	for mi: MeshInstance3D in out.get_children():
		mi.material_override = _material("pool" if mi.name == &"Pool" else id)
	return out


## Po wyjściu z farmy siatki i materiały nie zostają w pamięci.
static func close() -> void:
	active = false
	if _library:
		_library.free()
		_library = null
	_mats.clear()


static func _material(id: String) -> ShaderMaterial:
	if not _mats.has(id):
		if id == "pool":
			var wet := ShaderMaterial.new()
			wet.shader = WATER
			_mats[id] = wet
		else:
			_mats[id] = LandFlora.material("machine", PALETTES[id])
	return _mats[id]

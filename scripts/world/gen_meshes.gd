class_name GenMeshes
extends Resource
## Wynik generatora obiektu (ProcGen): siatki wszystkich poziomów szczegółów i klucze materiałów.
## Zapisywany w pamięci podręcznej (user://gen_cache), więc kolejne uruchomienia tylko go wczytują.

## Nazwa części -> siatka: "Bark", "Leaves", ... (pełne) oraz te same z przyrostkiem "_mid" i "_far".
@export var meshes: Dictionary = {}
## Nazwa części (bez przyrostka) -> klucz materiału dla ProcGen.material(), np. "tree/lanternwood/leaf".
@export var materials: Dictionary = {}
## Kolizja: Vector2(promień, wysokość) walca u podstawy; zero = bez kolizji.
@export var collider := Vector2.ZERO
## Przesunięcie środka walca kolizji w poziomie (pochylone pnie).
@export var collider_offset := Vector3.ZERO
## Rozmiar obiektu (do kadrowania i rozsiewu).
@export var size := Vector3.ONE


## Zasięgi od kamery: pełne do `near`, "_mid" do `mid`, "_far" do `far` (0 = bez końca).
## `near` = 0: tylko pełne siatki, zawsze widoczne. Uproszczone nie rzucają cienia.
## `tiers` = 2: bez wersji "_mid" (pełna do `near`, najlżejsza od `near` do `far`).
func instantiate(near := 0.0, far := 0.0, mid := 0.0, tiers := 3) -> Node3D:
	var root := Node3D.new()
	root.name = "Gen"
	if near > 0.0 and mid <= 0.0:
		mid = near + (far - near) * 0.3 if far > 0.0 else near * 2.0
	for mesh_name: String in meshes:
		var tier := 2 if mesh_name.ends_with("_far") else (1 if mesh_name.ends_with("_mid") else 0)
		if tier > 0 and near <= 0.0:
			continue
		if tiers == 2 and tier == 1:
			continue
		var part := mesh_name.trim_suffix("_mid").trim_suffix("_far")
		var instance := MeshInstance3D.new()
		instance.name = mesh_name
		instance.mesh = meshes[mesh_name]
		instance.material_override = ProcGen.material(materials.get(part, ""))
		if near > 0.0:
			var ranges := [Vector2(0.0, near), Vector2(near, mid), Vector2(mid if tiers == 3 else near, far)]
			instance.visibility_range_begin = ranges[tier].x
			instance.visibility_range_end = ranges[tier].y
			if tier > 0:
				instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(instance)
	return root

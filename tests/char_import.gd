class_name CharImport
## Ustawienia importu postaci (kontrakt: docs/Postacie_kontrakt.md, Import w Godocie). Używają:
## tests/_setup_char_imports.gd (każdy model w art/models/chars/) i tests/retarget/_setup_retarget.gd (test UAL).
## Klucze opcji z kodu Godota 4.7 (editor/import/3d/post_import_plugin_skeleton_*.cpp); zapis w pliku .import modelu.

## Wspólna mapa 1:1 dla modeli z nazwami kości z profilu (każda kość profilu -> ta sama nazwa).
const HUMANOID_MAP := "res://art/models/chars/humanoid_bone_map.tres"
const SKELETON_NAME := "GeneralSkeleton"
## Skrypt po imporcie postaci (kolor w wierzchołkach we wszystkich materiałach).
const POST_IMPORT := "res://tests/char_post_import.gd"


## Mapa kości (profil humanoida -> nazwy w modelu) zapisana jako BoneMap.
static func save_bone_map(path: String, bones: Dictionary) -> void:
	var bm := BoneMap.new()
	bm.profile = SkeletonProfileHumanoid.new()
	for p in bones:
		bm.set_skeleton_bone_name(StringName(p), StringName(bones[p]))
	var err := ResourceSaver.save(bm, path)
	print("mapa kości %s: %d kości, zapis %s" % [path, bones.size(), "ok" if err == OK else str(err)])


## Mapa 1:1 całego profilu (HUMANOID_MAP).
static func save_humanoid_map() -> void:
	var profile := SkeletonProfileHumanoid.new()
	var bones := {}
	for i in profile.bone_size:
		bones[profile.get_bone_name(i)] = profile.get_bone_name(i)
	save_bone_map(HUMANOID_MAP, bones)


## Opcje przenoszenia animacji dla szkieletu `skeleton_key` ("PATH:<ścieżka węzła>") w pliku .import modelu:
## kości z mapy dostają nazwy z profilu, szkielet nazywa się GeneralSkeleton (unikalna nazwa, więc ścieżki
## animacji z bibliotek %GeneralSkeleton:<kość> trafiają w każdy model), osie spoczynkowe z profilu.
## Zwraca false, gdy modelu nie zaimportowano jeszcze ani razu (brak pliku .import).
static func configure(glb: String, skeleton_key: String, map_path: String, fix_silhouette: bool, post_import := "") -> bool:
	var import_path := glb + ".import"
	if not FileAccess.file_exists(import_path):
		print("brak %s: najpierw --import, potem uruchom skrypt jeszcze raz" % import_path)
		return false
	var cfg := ConfigFile.new()
	cfg.load(import_path)
	var sub: Dictionary = cfg.get_value("params", "_subresources", {})
	var nodes: Dictionary = sub.get("nodes", {})
	nodes[skeleton_key] = {
		"retarget/bone_map": load(map_path),
		"retarget/bone_renamer/rename_bones": true,
		"retarget/bone_renamer/unique_node/make_unique": true,
		"retarget/bone_renamer/unique_node/skeleton_name": SKELETON_NAME,
		"retarget/rest_fixer/apply_node_transforms": true,
		"retarget/rest_fixer/normalize_position_tracks": true,
		"retarget/rest_fixer/reset_all_bone_poses_after_import": true,
		"retarget/rest_fixer/retarget_method": 1,
		"retarget/rest_fixer/keep_global_rest_on_leftovers": true,
		"retarget/rest_fixer/fix_silhouette/enable": fix_silhouette,
		"retarget/rest_fixer/fix_silhouette/filter": [&"LeftFoot", &"RightFoot"],
		"retarget/rest_fixer/fix_silhouette/threshold": 15.0,
		"retarget/rest_fixer/fix_silhouette/base_height_adjustment": 0.0,
		"retarget/remove_tracks/except_bone_transform": false,
		"retarget/remove_tracks/unimportant_positions": true,
		"retarget/remove_tracks/unmapped_bones": 1,  # ścieżki kości spoza mapy (np. końcówki palców UAL) usunięte
	}
	sub["nodes"] = nodes
	cfg.set_value("params", "_subresources", sub)
	if post_import != "":
		cfg.set_value("params", "import_script/path", post_import)
	cfg.save(import_path)
	print("opcje importu: ", import_path)
	return true

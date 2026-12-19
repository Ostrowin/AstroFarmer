extends Node
## Ustawienia importu każdego modelu w art/models/chars/ (kontrakt postaci: docs/Postacie_kontrakt.md):
## wspólna mapa kości 1:1 do profilu humanoida, szkielet GeneralSkeleton i kolor w wierzchołkach we wszystkich
## materiałach (CharImport, tests/char_post_import.gd); to samo dla bibliotek klipów w art/models/anims/.
## Po nowym modelu albo klipach z Blendera:
##   Godot_console --headless --path . --import
##   Godot_console --headless --path . res://tests/_setup_char_imports.tscn
##   Godot_console --headless --path . --import
## Walidator (tests/test_characters.gd) zgłasza model bez tych ustawień (kod `import`).

const CHARS_DIR := "res://art/models/chars"
const SKELETON_KEY := "PATH:Rig/Skeleton3D"
## Biblioteki klipów z Blendera (sam szkielet z kontraktu; 60 klatek na sekundę, jak w tools/blender/chars/anim.py).
const ANIMS_DIR := "res://art/models/anims"
const ANIMS_FPS := 60


func _ready() -> void:
	CharImport.save_humanoid_map()
	var count := 0
	for path in _glbs(CHARS_DIR):
		if CharImport.configure(path, SKELETON_KEY, CharImport.HUMANOID_MAP, false, CharImport.POST_IMPORT):
			count += 1
	print("modeli postaci z ustawieniami importu: %d" % count)
	for path in _glbs(ANIMS_DIR):
		if CharImport.configure(path, SKELETON_KEY, CharImport.HUMANOID_MAP, false):
			var cfg := ConfigFile.new()
			cfg.load(path + ".import")
			cfg.set_value("params", "animation/fps", ANIMS_FPS)
			cfg.save(path + ".import")
	get_tree().quit()


func _glbs(dir: String) -> Array[String]:
	var out: Array[String] = []
	for sub in DirAccess.get_directories_at(dir):
		out.append_array(_glbs(dir.path_join(sub)))
	for file in DirAccess.get_files_at(dir):
		if file.get_extension() == "glb":
			out.append(dir.path_join(file))
	return out

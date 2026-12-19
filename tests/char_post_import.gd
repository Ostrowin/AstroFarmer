@tool
extends EditorScenePostImport
## Skrypt po imporcie modeli postaci (art/models/chars/, ustawia go tests/_setup_char_imports.tscn przez CharImport).
## Kontrakt (docs/Postacie_kontrakt.md): kolor w wierzchołkach (Col) mnoży kolor każdego materiału postaci.
## Importer glTF włącza to niekonsekwentnie (w farmerze v2 tkanina bez, reszta z), więc ustawiamy wszędzie;
## części, które mają pokazać sam kolor materiału, mają w wierzchołkach biel.


func _post_import(scene: Node) -> Object:
	for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s) as BaseMaterial3D
			if m:
				m.vertex_color_use_as_albedo = true
	return scene

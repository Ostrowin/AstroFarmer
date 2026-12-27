extends RefCounted
## Serce grzybni (szkic kroku 3): niski, ciemny guz z korzeniami, z którego wychodzą nitki. Miejsca: ForestTerrain.hearts.

const Giants := preload("res://scripts/fx/forest_giants.gd")


## Promień guza 1 m, korzenie sięgają ok. 2 m, wysokość 0,5.
static func mesh() -> ArrayMesh:
	var roots := 7
	var line := [Vector2(0.0, 0.5), Vector2(0.35, 0.48), Vector2(0.7, 0.36), Vector2(0.95, 0.16), Vector2(1.25, 0.03), Vector2(1.6, -0.05), Vector2(2.0, -0.16)]
	var point := func(i: int, u: float) -> Array:
		var p: Vector2 = line[i]
		var a := u * TAU
		var ridge := pow(0.5 + 0.5 * sin(a * roots + sin(a * 2.0) * 1.6 + sin(a) * 0.8), 1.6)
		var out := smoothstep(0.5, 1.2, p.x)
		var r := p.x * (1.0 + 0.1 * sin(a * 3.0)) * lerpf(1.0, 0.5 + 0.55 * ridge, out)
		var y := p.y + out * (ridge * 0.3 - 0.12) * (1.0 - smoothstep(1.4, 2.0, p.x))
		var c := Color("150f2a").lerp(Color("37295e"), clampf(ridge * out + 0.35 * (1.0 - p.x), 0.0, 1.0))
		c.a = lerpf(1.0, 0.6, out * (1.0 - ridge))
		return [Vector3(cos(a) * r, y, sin(a) * r), c, Vector2(u, p.x)]
	var out_mesh := ArrayMesh.new()
	Giants._add_grid(out_mesh, line.size(), 56, point, Giants._paint(0.0, 3.0))
	return out_mesh


static func build(terrain: ForestTerrain) -> MultiMeshInstance3D:
	var at: Array[Transform3D] = []
	for i in terrain.hearts.size():
		var h := terrain.hearts[i]
		if i < 2 or terrain.in_canyon(h.x, h.y) or terrain.in_pit(h.x, h.y, 2.0) or terrain.slope_at(h.x, h.y) > 0.25 or terrain.cave_at(h.x, h.y, 2.0) >= 0:
			continue  # arena ma bossa, Grota własny wystrój
		at.append(Transform3D(Basis(Vector3.UP, h.w) * Basis.from_scale(Vector3.ONE * 1.1), terrain.surface_point(h.x, h.y)))
	var mm := MultiMeshInstance3D.new()
	mm.multimesh = MultiMesh.new()
	mm.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	mm.multimesh.mesh = mesh()
	mm.multimesh.instance_count = at.size()
	for i in at.size():
		mm.multimesh.set_instance_transform(i, at[i])
	return mm

extends RefCounted
## Czy gracz naprawdę wejdzie po schodach z półek: ciało o wymiarach gracza skacze z każdego stopnia na następny.
## Każdy skok próbuje z kilku miejsc stopnia naraz; wystarczy, że uda się z jednego. Używa test_forest.

const WALK := 5.0
const JUMP := 5.5  # jak w player.gd
const TIME := 2.2


## Numery stopni, z których nie da się iść dalej (-1 = z ziemi na pierwszy, ostatni = na krawędź). Pusta lista: schody działają.
static func stuck(stair: Array, terrain: ForestTerrain, parent: Node) -> Array[int]:
	var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
	var tries := []  # [stopień, ciało, cel, y do osiągnięcia]
	for k in range(-1, stair.size()):
		var here: Transform3D = stair[maxi(k, 0)]
		var last := k == stair.size() - 1
		var goal: Vector3
		if last:
			goal = here.origin - here.basis.z.normalized() * 6.0
			goal.y = here.origin.y + 0.5
		else:
			var next: Transform3D = stair[k + 1]
			goal = next.origin + next.basis.z.normalized() * 0.8
		for side: float in [-1.2, -0.8, -0.4, 0.0, 0.4, 0.8, 1.2]:
			for out: float in [0.5, 0.9, 1.3]:
				var from := here.origin + here.basis.x.normalized() * side + here.basis.z.normalized() * (out if k >= 0 else out + 1.4)
				if k < 0:
					from.y = terrain.mesh_height_at(from.x, from.z)
				var body := CharacterBody3D.new()
				body.collision_layer = 0
				body.collision_mask = 1
				body.floor_snap_length = 0.3
				var shape := CapsuleShape3D.new()
				shape.radius = 0.4
				shape.height = 1.8
				var cs := CollisionShape3D.new()
				cs.shape = shape
				cs.position.y = 0.9
				body.add_child(cs)
				parent.add_child(body)
				body.global_position = from + Vector3(0, 0.12, 0)
				if body.test_move(body.global_transform, Vector3(0, 0.01, 0)):  # tu gracz by się nie zmieścił
					body.free()
					continue
				tries.append([k, body, goal, last])
	var done := {}
	for tick in int(TIME * Engine.physics_ticks_per_second):
		await parent.get_tree().physics_frame
		var delta := 1.0 / Engine.physics_ticks_per_second
		for t: Array in tries:
			var body: CharacterBody3D = t[1]
			var goal: Vector3 = t[2]
			var to := goal - body.global_position
			if body.is_on_floor() and (absf(to.y) < 0.35 if not t[3] else (to.y < 2.0 and Vector2(to.x, to.z).length() < 4.5)):
				done[t[0]] = true
			var flat := Vector3(to.x, 0, to.z).limit_length(0.4) / 0.4 * WALK
			body.velocity.x = flat.x
			body.velocity.z = flat.z
			if body.is_on_floor() and (to.y > 0.3 or t[3]):
				body.velocity.y = JUMP
			else:
				body.velocity.y -= gravity * delta
			body.move_and_slide()
	var out: Array[int] = []
	for t: Array in tries:
		(t[1] as Node).queue_free()
	for k in range(-1, stair.size()):
		if not done.has(k):
			out.append(k)
	return out

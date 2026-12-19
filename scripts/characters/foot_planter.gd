class_name FootPlanter
extends SkeletonModifier3D
## Stopy na terenie: modyfikator szkieletu po animacji (część CharacterVisual, kontrakt: docs/Postacie_kontrakt.md).
## Animacje są robione na płaskiej ziemi. Tu, co klatkę:
##   1. długość kroku: stopy z animacji przesuwane wzdłuż kierunku ruchu względem bioder (`stride_scale`, `stride_dir`,
##      dopasowanie kroku do prędkości postaci bez przyspieszania animacji ponad miarę); na zboczu krok krótszy,
##   2. promień w dół pod każdą stopą (od bioder w górę o ray_up do ray_down poniżej) mierzy, o ile teren pod nią
##      jest wyżej albo niżej niż początek modelu (ziemia z animacji),
##   3. biodra schodzą o tyle, ile trzeba niższej stopie (pod górkę i na schodku nogi się nie prostują na siłę),
##      do tego przysiad (`extra_drop`, np. po lądowaniu) i pochylenie całego ciała wokół punktu na ziemi
##      pod biodrami (`body_tilt`, np. przy przyspieszaniu i w zakręcie); stopy zostają tam, gdzie były,
##   4. stopy w miejscu (`lock_feet`, postać stoi): stopa trzyma się ziemi, a gdy ciało obróci się albo przesunie
##      za daleko od niej, robi krok (łuk w górę, potem druga noga),
##   5. każda noga sięga do celu przez IK dwóch kości (udo, goleń); kolano zgina się w tę samą stronę co w animacji,
##   6. stopa oparta o ziemię pochyla się do terenu, a w kroku zostaje jak w animacji.
## Na płaskiej ziemi bez ruchu nic nie zmienia (cel = stopa z animacji). W powietrzu (grounded = false) cele wracają
## do animacji.

## Nogi: [{upper, lower, foot}] (indeksy kości).
var legs: Array[Dictionary] = []
var hips := -1
var collision_mask := 1
## Zasięg promienia: od ray_up nad do ray_down pod początkiem modelu (m).
var ray_up := 0.5
var ray_down := 0.7
## Największe obniżenie bioder (m).
var max_drop := 0.35
## Szybkość dochodzenia do nowego terenu (1/s): większa = szybsza, mniejsza = gładsza.
var smooth := 14.0
## Wysokość kostki nad podeszwą w pozie spoczynkowej; powyżej (+ swing_height) stopa jest w kroku.
var swing_height := 0.12
## Ciała, których promień nie widzi (własne ciało postaci).
var exclude: Array[RID] = []
## Na ziemi: false (skok, upadek) = cele z animacji.
var grounded := true

## Mnożnik długości kroku (1 = jak w animacji) wzdłuż kierunku ruchu `stride_dir` (osie szkieletu, poziomo).
var stride_scale := 1.0
var stride_dir := Vector3.BACK
## Pochylenie całego ciała (osie szkieletu) wokół punktu na ziemi pod biodrami.
var body_tilt := Quaternion.IDENTITY
## Dodatkowe obniżenie bioder (m, dodatnie = w dół), np. przysiad po lądowaniu.
var extra_drop := 0.0
## Stopy w miejscu, gdy postać stoi (kroki przy obrocie). Włączanie i wyłączanie jest płynne.
var lock_feet := false
## Krok, gdy stopa odjedzie od miejsca z animacji o tyle (m) albo obróci się o tyle (stopnie).
var step_distance := 0.13
var step_angle := 22.0
## Czas kroku (s) i wysokość łuku stopy (m).
var step_time := 0.2
var step_height := 0.07
## Dostawienie stopy: gdy ciało stoi już tyle sekund, a stopa jest dalej niż settle_distance (m) albo
## settle_angle (stopnie) od miejsca z animacji, jeszcze jeden krok (stopy nie zostają skręcone po obrocie).
var settle_after := 0.35
var settle_distance := 0.05
var settle_angle := 8.0

## Ostatni stan (do testów i podglądu): przesunięcie terenu pod stopami i obniżenie bioder (m), liczba kroków
## w miejscu od startu.
var offsets: Array[float] = []
var hip_drop := 0.0
var steps_taken := 0
var _normals: Array[Vector3] = []
## Stopy w miejscu, osobno dla każdej nogi: {pos, basis} na świecie, krok {t, from, from_basis} (t < 0: bez kroku).
var _locks: Array[Dictionary] = []
var _lock_weight := 0.0


func setup_legs(skeleton: Skeleton3D, hips_bone: int, leg_bones: Array) -> void:
	hips = hips_bone
	legs.clear()
	for leg: Array in leg_bones:
		legs.append({"upper": leg[0], "lower": leg[1], "foot": leg[2],
			"ankle": skeleton.get_bone_global_rest(leg[2]).origin.y})
	offsets.resize(legs.size())
	offsets.fill(0.0)
	_normals.resize(legs.size())
	_normals.fill(Vector3.UP)
	_locks.clear()
	for i in legs.size():
		_locks.append({"pos": Vector3.ZERO, "basis": Basis(), "held": false, "t": -1.0, "rest": 0.0})


## Waga stóp w miejscu (0..1), do testów i podglądu.
func lock_weight() -> float:
	return _lock_weight


func _process_modification_with_delta(delta: float) -> void:
	var skel := get_skeleton()
	if skel == null or hips < 0 or legs.is_empty() or not skel.is_inside_tree():
		return
	var xform := skel.global_transform
	var to_skel := xform.basis.inverse()
	var up := (to_skel * Vector3.UP).normalized()
	var space := skel.get_world_3d().direct_space_state
	var k := 1.0 - exp(-smooth * delta)
	var base := xform.origin
	var hips_pose := skel.get_bone_global_pose(hips)
	var stride := stride_scale if grounded else 1.0
	# Na zboczu krok krótszy (jak u biegacza pod górę): mniejsza różnica wysokości stóp, biodra nie kucają tak nisko.
	var slope_cos := clampf((_normals[0] + _normals[1]).normalized().y, 0.0, 1.0) if legs.size() >= 2 else 1.0  # normalne w świecie
	stride *= clampf(slope_cos * slope_cos, 0.6, 1.0)
	var anim_feet: Array[Transform3D] = []
	for i in legs.size():
		var foot := skel.get_bone_global_pose(legs[i]["foot"])
		if not is_equal_approx(stride, 1.0):
			var along := Vector3(stride_dir.x, 0.0, stride_dir.z).normalized()
			foot.origin += along * (foot.origin - hips_pose.origin).dot(along) * (stride - 1.0)
		anim_feet.append(foot)
		var target := 0.0
		var normal := Vector3.UP
		if grounded:
			var w := xform * foot.origin
			var query := PhysicsRayQueryParameters3D.create(Vector3(w.x, base.y + ray_up, w.z),
				Vector3(w.x, base.y - ray_down, w.z), collision_mask, exclude)
			var hit := space.intersect_ray(query)
			if not hit.is_empty():
				target = hit["position"].y - base.y
				normal = (hit["normal"] as Vector3).normalized()
		offsets[i] = lerpf(offsets[i], target, k)
		# lerp + normalized, nie slerp: normalne z terenu bywają minimalnie nieznormalizowane (slerp zgłasza błąd).
		_normals[i] = _normals[i].lerp(normal, k).normalized()

	hip_drop = clampf(minf(offsets.min(), 0.0), -max_drop, 0.0)
	var tilt := body_tilt if grounded else Quaternion.IDENTITY
	var pivot := hips_pose.origin - up * hips_pose.origin.dot(up)
	hips_pose.origin = pivot + tilt * (hips_pose.origin - pivot) + up * (hip_drop - maxf(extra_drop, 0.0))
	hips_pose.basis = Basis(tilt) * hips_pose.basis
	skel.set_bone_global_pose(hips, hips_pose)

	var lock_goal := 1.0 if lock_feet and grounded else 0.0
	_lock_weight = move_toward(_lock_weight, lock_goal, delta / (0.2 if lock_goal > 0.0 else 0.12))
	for i in legs.size():
		var leg: Dictionary = legs[i]
		var foot: Transform3D = anim_feet[i]
		var goal := foot.origin + up * offsets[i]
		var foot_basis := foot.basis
		if _lock_weight > 0.0:
			var held := _hold(i, xform * goal, xform.basis * foot.basis, delta)
			goal = goal.lerp(xform.affine_inverse() * held.origin, _lock_weight)
			foot_basis = foot_basis.slerp((to_skel * held.basis).orthonormalized(), _lock_weight)
		else:
			_locks[i]["held"] = false
			_locks[i]["t"] = -1.0
		var planted := 1.0 - clampf((foot.origin.dot(up) - leg["ankle"]) / swing_height, 0.0, 1.0)
		_solve(skel, leg, goal)
		var ground_tilt := Quaternion.IDENTITY.slerp(Quaternion(up, (to_skel * _normals[i]).normalized()), planted)
		var ankle := skel.get_bone_global_pose(leg["foot"]).origin
		skel.set_bone_global_pose(leg["foot"], Transform3D(Basis(ground_tilt) * foot_basis, ankle))


## Stopa w miejscu (świat): trzyma ostatnie oparcie; gdy cel z animacji odjedzie za daleko albo za bardzo się
## obróci, krok do celu (druga stopa czeka, aż pierwsza skończy).
func _hold(i: int, goal: Vector3, goal_basis: Basis, delta: float) -> Transform3D:
	var lock: Dictionary = _locks[i]
	if not lock["held"] or (lock["pos"] as Vector3).distance_to(goal) > 0.6:
		lock["held"] = true
		lock["pos"] = goal
		lock["basis"] = goal_basis.orthonormalized()
		lock["t"] = -1.0
	var t: float = lock["t"]
	if t >= 0.0:
		t = minf(t + delta / step_time, 1.0)
		lock["t"] = t
		var e := smoothstep(0.0, 1.0, t)
		var pos: Vector3 = (lock["from"] as Vector3).lerp(goal, e) + Vector3.UP * sin(PI * t) * step_height
		var basis: Basis = (lock["from_basis"] as Basis).slerp(goal_basis.orthonormalized(), e)
		if t >= 1.0:
			lock["pos"] = goal
			lock["basis"] = goal_basis.orthonormalized()
			lock["t"] = -1.0
		return Transform3D(basis, pos)
	var drift := Vector2(goal.x - lock["pos"].x, goal.z - lock["pos"].z).length()
	var turn := _yaw_between(lock["basis"], goal_basis)
	# Czas bezruchu celu (ciało przestało się obracać i przesuwać): dopiero wtedy dostawienie.
	var last: Transform3D = lock.get("goal", Transform3D(goal_basis, goal))
	var moving := last.origin.distance_to(goal) > 0.05 * delta or _yaw_between(last.basis, goal_basis) > deg_to_rad(5.0) * delta
	lock["goal"] = Transform3D(goal_basis, goal)
	lock["rest"] = 0.0 if moving else float(lock["rest"]) + delta
	var far := drift > step_distance or turn > deg_to_rad(step_angle)
	var settle := float(lock["rest"]) > settle_after and (drift > settle_distance or turn > deg_to_rad(settle_angle))
	if (far or settle) and not _other_stepping(i) and _lock_weight > 0.5:
		lock["from"] = lock["pos"]
		lock["from_basis"] = lock["basis"]
		lock["t"] = 0.0
		steps_taken += 1
	return Transform3D(lock["basis"], lock["pos"])


func _other_stepping(i: int) -> bool:
	for j in _locks.size():
		if j != i and float(_locks[j]["t"]) >= 0.0:
			return true
	return false


## Kąt obrotu wokół pionu między dwoma ustawieniami stopy (oś stopy wzdłuż kości: Y).
func _yaw_between(a: Basis, b: Basis) -> float:
	var fa := a.y
	var fb := b.y
	fa.y = 0.0
	fb.y = 0.0
	if fa.length_squared() < 0.0001 or fb.length_squared() < 0.0001:
		return 0.0
	return fa.normalized().angle_to(fb.normalized())


## IK dwóch kości: udo i goleń tak, żeby kostka trafiła w `target` (osie szkieletu).
func _solve(skel: Skeleton3D, leg: Dictionary, target: Vector3) -> void:
	var upper := skel.get_bone_global_pose(leg["upper"])
	var hip := upper.origin
	var knee := skel.get_bone_global_pose(leg["lower"]).origin
	var ankle := skel.get_bone_global_pose(leg["foot"]).origin
	var thigh := hip.distance_to(knee)
	var shin := knee.distance_to(ankle)
	var reach := target - hip
	if reach.length() < 0.001 or thigh < 0.001 or shin < 0.001:
		return
	var dist := clampf(reach.length(), absf(thigh - shin) + 0.001, thigh + shin - 0.001)
	var dir := reach.normalized()
	# Kolano w stronę, w którą zgina je animacja (składowa kolana prostopadła do linii biodro-kostka).
	var line := (ankle - hip).normalized()
	var pole := (knee - hip) - line * (knee - hip).dot(line)
	if pole.length() < 0.0005:
		pole = Vector3.BACK  # noga prosta: kolano do przodu (+Z, model patrzy w +Z)
	pole = pole - dir * pole.dot(dir)
	if pole.length() < 0.0005:
		return
	pole = pole.normalized()
	var cos_a := clampf((thigh * thigh + dist * dist - shin * shin) / (2.0 * thigh * dist), -1.0, 1.0)
	var new_knee := hip + (dir * cos_a + pole * sqrt(1.0 - cos_a * cos_a)) * thigh
	var new_ankle := hip + dir * dist
	var turn := Quaternion((knee - hip).normalized(), (new_knee - hip).normalized())
	skel.set_bone_global_pose(leg["upper"], Transform3D(Basis(turn) * upper.basis, hip))
	var lower := skel.get_bone_global_pose(leg["lower"])
	var moved_ankle := skel.get_bone_global_pose(leg["foot"]).origin
	var bend := Quaternion((moved_ankle - lower.origin).normalized(), (new_ankle - lower.origin).normalized())
	skel.set_bone_global_pose(leg["lower"], Transform3D(Basis(bend) * lower.basis, lower.origin))

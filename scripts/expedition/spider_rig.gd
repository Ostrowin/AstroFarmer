class_name SpiderRig
extends Node3D
## Nogi wielkich pająków lasu: stopy stoją na ziemi tam, gdzie stanęły, i przestępują, gdy ciało odejdzie za daleko.
## Każda stopa szuka własnej wysokości, więc na pochyłości nogi zginają się nierówno, a ciało trzyma się nad nimi.
## Spindler ma nogi z dwóch odcinków, Królowa z trzech (dwa stawy). Kształty: scripts/fx/forest_spiders.gd.

const SHAPES := preload("res://scripts/fx/forest_spiders.gd")

## (x, z) -> y ziemi.
var ground: Callable
## Ciało w świecie: zero to ziemia pod nim, +Z to przód. Ustawia stwór, rig dodaje tylko wysokość i przechył.
var body := Transform3D.IDENTITY
var legs: Array[Dictionary] = []
var stride := 1.0
var step_time := 0.26
var step_lift := 0.8
## Ile razy stopa przestąpiła (dla testu i dźwięku).
var steps := 0
## Nogi zwisają pod ciałem (Królowa w powietrzu), nie szukają ziemi.
var dangling := false

signal stepped(at: Vector3)

var _skeleton: Skeleton3D
var _last := Vector3.INF
var _pace := Vector3.ZERO


## `spec`: [kąt, biodro (w układzie ciała), stawy..., stopa] jako punkty w układzie ciała.
func setup(kind: String, points: Array, thick: float) -> void:
	var lens := []
	for p: Array in points:
		var list := []
		for i in p.size() - 1:
			list.append((p[i] as Vector3).distance_to(p[i + 1]))
		lens.append(list)
		var foot: Vector3 = p[-1]
		var out := Vector3(foot.x, 0, foot.z).normalized()
		var spike := (p[-2] as Vector3) - foot
		legs.append({"hip": p[0], "lens": list, "home": foot, "foot": foot, "from": foot, "to": foot, "t": 1.0,
			"spike": atan2(spike.dot(out), spike.y) if list.size() == 3 else 0.0, "bend": 0.0, "held": Vector3.INF, "arm": foot.y > 0.5})
	_skeleton = Skeleton3D.new()
	add_child(_skeleton)
	var skin := Skin.new()
	var bone := 0
	for list: Array in lens:
		for i in list.size():
			_skeleton.add_bone("b%d" % bone)
			skin.add_bind(bone, Transform3D.IDENTITY)
			bone += 1
	var mi := MeshInstance3D.new()
	mi.name = "Legs"
	mi.mesh = SHAPES.legs_mesh(kind, lens, thick)
	mi.custom_aabb = AABB(Vector3(-14, -8, -14), Vector3(28, 26, 28))
	_skeleton.add_child(mi)
	mi.skin = skin
	mi.skeleton = mi.get_path_to(_skeleton)


static func queen_points() -> Array:
	var out := []
	for l: Array in SHAPES.QUEEN_LEGS:
		var d := Vector3(sin(l[0]), 0, cos(l[0]))
		out.append([Vector3(0.6 * sin(l[0]), 4.6, 0.5 * maxf(cos(l[0]), 0.0)), d * float(l[1]) + Vector3(0, l[2], 0), d * float(l[3]) + Vector3(0, l[4], 0), d * float(l[5]) + Vector3(0, l[6], 0)])
	return out


static func spindler_points() -> Array:
	var out := []
	for l: Array in SHAPES.SPINDLER_LEGS:
		var d := Vector3(sin(l[0]), 0, cos(l[0]))
		var hip := Vector3(0, SHAPES.SPINDLER_HIPS - 0.05, 0)
		out.append([hip + d * 0.65, d * float(l[1]) + Vector3(0, SHAPES.SPINDLER_HIPS + float(l[2]), 0), d * float(l[3])])
	return out


## Stopy od razu na swoich miejscach (narodziny, lądowanie). `spread` < 1 = złożone pod ciałem.
func plant(spread := 1.0) -> void:
	for leg in legs:
		var p := _home(leg, spread)
		leg["foot"] = p
		leg["to"] = p
		leg["from"] = p
		leg["t"] = 1.0


func _home(leg: Dictionary, spread := 1.0) -> Vector3:
	var h: Vector3 = leg["home"]
	var p := body * Vector3(h.x * spread, 0, h.z * spread)
	if leg["arm"]:
		return p + Vector3(0, h.y, 0)
	p.y = float(ground.call(p.x, p.z))
	# Pod górę stopa jest blisko biodra, a noga nie złoży się w nieskończoność: staje wtedy dalej od ciała. W dół odwrotnie.
	var lens: Array = leg["lens"]
	var hip: Vector3 = body * (leg["hip"] as Vector3)
	var out := Vector3(p.x - hip.x, 0, p.z - hip.z).normalized()
	for push in 8:
		var far := _ankle(leg, p, out).distance_to(hip)
		if spread < 1.0:
			break
		if far < absf(float(lens[0]) - float(lens[1])) + 0.55:
			p += out * 0.35
		elif far > float(lens[0]) + float(lens[1]) - 0.35 and Vector2(p.x - hip.x, p.z - hip.z).length() > 0.7:
			p -= out * 0.35
		else:
			break
		p.y = float(ground.call(p.x, p.z))
	return p


## Punkt, do którego muszą sięgnąć dwa pierwsze odcinki: stopa albo drugi staw nad nią.
func _ankle(leg: Dictionary, foot: Vector3, out: Vector3) -> Vector3:
	if (leg["lens"] as Array).size() < 3:
		return foot
	var a := float(leg["spike"]) - 0.75 * float(leg["bend"])
	return foot + (Vector3.UP * cos(a) + out * sin(a)) * float(leg["lens"][2])


## Średnia wysokość ziemi pod stopami i nachylenie, po którym stoi stwór: [y, normalna].
func stance() -> Array:
	var y := 0.0
	var n := 0
	var ahead := Vector2.ZERO
	var flat := 0.0
	for leg in legs:
		if leg["arm"]:
			continue
		n += 1
		y += (leg["foot"] as Vector3).y
	y /= n
	for leg in legs:
		if leg["arm"]:
			continue
		var off := (leg["foot"] as Vector3) - body.origin
		ahead += Vector2(off.x, off.z) * (off.y + body.origin.y - y)
		flat += 0.5 * (off.x * off.x + off.z * off.z)
	var slope := ahead / maxf(flat, 0.1)
	return [y, Vector3(-slope.x, 1.0, -slope.y).normalized()]


## Klatka: kroki i ustawienie kości. Wołać po przesunięciu `body`.
func tick(delta: float) -> void:
	if _last != Vector3.INF and delta > 0.0:
		_pace = _pace.lerp((body.origin - _last) / delta, minf(delta * 8.0, 1.0))
	_last = body.origin
	var walking := 0
	for leg in legs:
		walking += 1 if leg["t"] < 1.0 else 0
	for k in legs.size():
		var leg := legs[k]
		if leg["held"] != Vector3.INF:  # tą nogą rusza atak
			leg["foot"] = leg["held"]
			leg["to"] = leg["held"]
			leg["t"] = 1.0
			continue
		if dangling or leg["arm"]:
			var rest := _home(leg) if not dangling else body * Vector3(leg["home"].x * 0.35, -0.6, leg["home"].z * 0.35)
			leg["foot"] = (leg["foot"] as Vector3).lerp(rest, 1.0 - exp(-delta * 7.0))
			leg["to"] = leg["foot"]
			leg["t"] = 1.0
			continue
		if leg["t"] < 1.0:
			leg["t"] = minf(float(leg["t"]) + delta / step_time, 1.0)
			var t := smoothstep(0.0, 1.0, float(leg["t"]))
			var p: Vector3 = (leg["from"] as Vector3).lerp(leg["to"], t)
			var arc := sin(PI * float(leg["t"]))
			p.y = maxf(p.y, float(ground.call(p.x, p.z))) + arc * step_lift
			leg["foot"] = p
			leg["bend"] = arc
			if leg["t"] >= 1.0:
				leg["bend"] = 0.0
				leg["foot"] = leg["to"]
				steps += 1
				stepped.emit(leg["foot"])
			continue
		var goal := _home(leg)
		var off := Vector2(goal.x - leg["foot"].x, goal.z - leg["foot"].z).length()
		var beside: bool = legs[(k + 1) % legs.size()]["t"] < 1.0 or legs[(k + legs.size() - 1) % legs.size()]["t"] < 1.0
		var stuck := float(leg.get("strain", 0.0)) > 0.12 and off > 0.25  # noga już nie sięga: przestępuje od razu
		if (off > stride and walking < 2 and not beside) or off > stride * 2.2 or stuck:
			var ahead := goal + Vector3(_pace.x, 0, _pace.z).limit_length(stride * 3.0) * step_time
			ahead.y = float(ground.call(ahead.x, ahead.z))
			leg["from"] = leg["foot"]
			leg["to"] = ahead
			leg["t"] = 0.0
			walking += 1
	_place_bones()


## Najdalszy punkt na ziemi, do którego ta noga sięga w tę stronę.
func reach_to(k: int, goal: Vector3) -> Vector3:
	var leg := legs[k]
	var hip: Vector3 = body * (leg["hip"] as Vector3)
	var lens: Array = leg["lens"]
	var high := hip.y - goal.y - (float(lens[2]) if lens.size() == 3 else 0.0)
	var arm := (float(lens[0]) + float(lens[1])) * 0.97
	var far := sqrt(maxf(arm * arm - high * high, 1.0))
	var flat := Vector3(goal.x - hip.x, 0, goal.z - hip.z)
	if flat.length() > far:
		goal = hip + flat.normalized() * far
		goal.y = float(ground.call(goal.x, goal.z))
	return goal


func _place_bones() -> void:
	_skeleton.global_transform = Transform3D(Basis.IDENTITY, body.origin)
	var bone := 0
	for leg in legs:
		var lens: Array = leg["lens"]
		var hip: Vector3 = body * (leg["hip"] as Vector3)
		var foot: Vector3 = leg["foot"]
		var out := Vector3(foot.x - hip.x, 0, foot.z - hip.z)
		out = out.normalized() if out.length() > 0.2 else body.basis * Vector3(leg["home"].x, 0, leg["home"].z).normalized()
		var end := foot
		var way := Vector3.UP
		if lens.size() == 3:  # drugi staw: kolec stoi prawie pionowo, a w kroku i w zamachu podwija się pod nogę
			var a := float(leg["spike"]) - 0.75 * float(leg["bend"])
			way = Vector3.UP * cos(a) + out * sin(a)
			end = foot + way * float(lens[2])
		var l0: float = lens[0]
		var l1: float = lens[1]
		var line := end - hip
		var far := clampf(line.length(), absf(l0 - l1) + 0.05, l0 + l1 - 0.02)
		leg["strain"] = absf(far - line.length())
		var dir := line.normalized()
		end = hip + dir * far
		var pole := Vector3.UP * 1.0 + out * 0.15
		pole = (pole - dir * pole.dot(dir)).normalized()
		var along := (l0 * l0 - l1 * l1 + far * far) / (2.0 * far)
		var knee := hip + dir * along + pole * sqrt(maxf(l0 * l0 - along * along, 0.0))
		_bone(bone, hip, knee, out)
		_bone(bone + 1, knee, end, out)
		bone += 2
		if lens.size() == 3:
			_bone(bone, end, end - way * float(lens[2]), out)
			leg["tip"] = end - way * float(lens[2])
			bone += 1
		else:
			leg["tip"] = end


func _bone(i: int, from: Vector3, to: Vector3, out: Vector3) -> void:
	var y := (to - from).normalized()
	var x := y.cross(out.cross(Vector3.UP)).normalized()
	var b := Basis(x, y, x.cross(y))
	_skeleton.set_bone_pose_position(i, from - body.origin)
	_skeleton.set_bone_pose_rotation(i, b.get_rotation_quaternion())

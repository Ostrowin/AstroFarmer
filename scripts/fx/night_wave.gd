class_name NightWave
extends Node
## Nocna fala światła od kroków farmera (docs/Styl_graficzny.md, „Noc”): pierścień biegnie po ziemi, roślinach i wodzie.
## Liczy ją shader (look_wave w look.gdshaderinc) z parametrów globalnych, bez żadnych lamp. Tworzy ją LandLook
## dla krain z kluczem "wave" w TUNE; kolor bierze z palety krainy. Farmer sam nie świeci.

## Najwyżej tyle pierścieni naraz (kolumny mat4).
const RINGS := 4
## Szybciej niż bieg farmera: wolniejszy pierścień (2,2 m/s ze szkicu łąki) zostawał za kamerą i nie było go widać.
const SPEED := 9.0
## Najkrótszy odstęp między pierścieniami; gdy farmer stoi, nowe nie powstają.
const EVERY := 2.0
## Droga od ostatniego pierścienia, po której krok może puścić nowy.
const STRIDE := 0.8
const HALF_LIFE := 12.0
## Tu pierścień do końca gaśnie, zanim jego miejsce zajmie nowy.
const REACH := 32.0
const LANDING := 1.5
## Każdy starszy pierścień jest tyle razy słabszy, więc mocny jest tylko najnowszy.
const OLDER := 0.6
const AIR_GRACE := 0.25

## Pierścienie: x, z, promień, siła startowa.
var rings: Array[Vector4] = []

var _follow: Node3D
var _amount := 0.0
var _since := EVERY
var _last := Vector3.INF
var _air := 0.0


func setup(follow: Node3D) -> void:
	name = "NightWave"
	_follow = follow


## Kolor liniowy i siła 0..1 (noc). Woła LandLook.apply co klatkę.
func paint(color: Color, amount: float) -> void:
	_amount = amount
	ShaderGlobals.set_wave_color(color, amount)


func _exit_tree() -> void:
	ShaderGlobals.set_wave_color(Color.BLACK, 0.0)
	ShaderGlobals.set_wave_rings(Projection(Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO))


func _process(delta: float) -> void:
	if _amount <= 0.0:
		rings.clear()
		_last = Vector3.INF
		return
	advance(delta)
	_walk(delta)
	_send()


## Przesuwa pierścienie i usuwa te, które zgasły.
func advance(delta: float) -> void:
	_since += delta
	for i in rings.size():
		rings[i].z += SPEED * delta
	rings = rings.filter(func(r: Vector4) -> bool: return r.z < REACH)


func _walk(delta: float) -> void:
	if not is_instance_valid(_follow) or not _follow.is_inside_tree() or _follow.get("vehicle") != null:
		_last = Vector3.INF
		return
	var p := _follow.global_position
	var body := _follow as CharacterBody3D
	if body and not body.is_on_floor():
		_air += delta
		return
	var landed := _air > AIR_GRACE
	_air = 0.0
	if _last == Vector3.INF:
		_last = p
	if landed:
		emit(p, LANDING)
	elif Vector2(p.x - _last.x, p.z - _last.z).length() >= STRIDE:
		emit(p, 1.0)


## Nowy pierścień, jeśli minął odstęp.
func emit(at: Vector3, strength: float) -> bool:
	if _since < EVERY:
		return false
	_since = 0.0
	_last = at
	rings.append(Vector4(at.x, at.z, 0.0, strength))
	if rings.size() > RINGS:
		rings.pop_front()
	return true


## Siła pierścienia o promieniu `r`: rusza 1-2,4 m od farmera, po 12 m ma połowę.
static func fade(r: float) -> float:
	return smoothstep(1.0, 2.4, r) * pow(0.5, r / HALF_LIFE) * (1.0 - smoothstep(REACH * 0.75, REACH, r))


func _send() -> void:
	var out: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
	for i in rings.size():
		var r := rings[i]
		out[i] = Vector4(r.x, r.y, r.z, r.w * fade(r.z) * pow(OLDER, rings.size() - 1 - i))
	ShaderGlobals.set_wave_rings(Projection(out[0], out[1], out[2], out[3]))

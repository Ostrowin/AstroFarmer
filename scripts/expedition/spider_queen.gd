class_name SpiderQueen
extends GiantSpider
## Królowa Pająków (13 m), boss pajęczego obszaru lasu. W spokoju wisi na niciach jako poszarpany kokon.
## Gdy gracz podejdzie albo strzeli: kokon drży, spada, fałdy się rozchylają i widać świecący worek (czuły punkt, x2).
##   Struny: nici nad całą kotliną drżą, pod nimi świecą czerwone pasy; tuż przed ciosem Królowa zastyga i błyska,
##     potem nici spadają na pasy. Za każdym razem pod innym kątem. Ranna (2/3 zdrowia) puszcza drugą falę w poprzek
##     pierwszej, a mocno ranna (1/3) obie naraz, w kratę.
##   Kosa: ramię w bok i nisko, czerwone koło; po zastygnięciu cała Królowa obraca się jak wrzeciono i zamiata dookoła.
##     Trzeba przeskoczyć albo wybiec. Ranna zamiata drugi raz, w przeciwną stronę.
##   Szczudło: ramię trzy razy uderza w czerwony krąg, za trzecim razem grzęźnie i Królowa opuszcza worek niżej.
##   Nici: wachlarz nici na ziemi; najpierw cienki czerwony ślad, potem jedwab, który przez chwilę spowalnia.
##   Spadek (od połowy zdrowia): fałdy się zamykają, Królowa wciąga się w górę, sunie nad gracza i spada.
## Gdy gracz ucieknie daleko, wraca na nici i odzyskuje siły. Na kolejnych wyprawach wisi znowu.

signal defeated

enum State { ASLEEP, SHAKE, FALL, OPEN, WALK, STAB_UP, STAB, STUCK, THREADS, RISE, HOVER, DROP, LEAVE, STRINGS, STRINGS_FALL, SCYTHE, SWEEP }

## Wszystkie liczby Królowej. Pierwsza wersja: trudności względem Puffkinga autor jeszcze nie ustalił.
const TUNE := {
	"health": 600.0,
	"notice": 12.0,
	"shake": 1.1,
	"fall": 0.35,
	"open": 0.8,
	"speed": 3.0,
	"turn": 1.5,
	"pause": 1.0,  # przerwa między atakami
	"stab_from": 8.0,  # bliżej niż tyle metrów bije ramieniem
	"stab_count": 3,
	"stab_first": 0.9,
	"stab_next": 0.6,
	"stab_aim_until": 0.65,
	"stab_time": 0.12,
	"stab_radius": 1.7,
	"stab_damage": 20.0,
	"stuck": 2.2,
	"threads": 5,
	"threads_long": 17.0,
	"threads_fan": 0.24,  # kąt między nićmi (rad)
	"threads_windup": 1.0,
	"threads_stay": 5.0,
	"threads_width": 0.6,
	"threads_damage": 8.0,
	"threads_slow": 0.45,
	"strings_windup": 1.5,  # zapowiedź pierwszej fali
	"strings_again": 1.15,  # zapowiedź drugiej fali, liczona od uderzenia pierwszej
	"strings_grid": 1.8,  # zapowiedź kraty
	"strings_hold": 0.16,  # tyle z zapowiedzi Królowa stoi zastygła, z błyskiem i dźwiękiem
	"strings_fall": 0.13,
	"strings_half": 1.1,  # połowa szerokości pasa
	"strings_gap": Vector2(4.6, 5.8),  # odstęp między osiami pasów
	"strings_grid_gap": Vector2(5.8, 7.0),
	"strings_damage": 22.0,
	"strings_lie": 1.2,  # tyle sekund leżą potem na ziemi (tylko widok)
	"strings_two_below": 0.67,  # od tej części zdrowia dwie fale po kolei
	"strings_grid_below": 0.34,  # a od tej krata
	"scythe_windup": 1.2,
	"scythe_radius": 8.0,
	"scythe_from": 80.0,  # tyle stopni obok gracza zaczyna ramię
	"scythe_time": 1.5,  # pełny obrót
	"scythe_ease": 1.25,  # rusza wolniej, potem przyspiesza
	"scythe_high": 0.8,  # stopy wyżej niż tyle: przeskoczone
	"scythe_damage": 24.0,
	"scythe_twice_below": 0.67,  # od tej części zdrowia wraca w drugą stronę
	"scythe_again": 1.3,  # przerwa przed powrotem; krótsza niż skok (1,1 s) byłaby nie do uniknięcia
	"scythe_fast_below": 0.34,
	"scythe_fast_time": 1.1,  # powrót mocno rannej
	"scythe_stuck": 1.5,
	"drop_below": 0.5,  # od jakiej części zdrowia
	"rise": 0.9,
	"hover": 1.8,
	"hover_speed": 7.0,
	"hover_lock": 0.55,  # tyle sekund przed spadkiem krąg już stoi
	"drop": 0.28,
	"drop_height": 9.0,
	"drop_radius": 4.6,
	"drop_damage": 26.0,
	"after_drop": 1.8,
	"leave_far": 24.0,  # tyle metrów poza obszarem...
	"leave_time": 6.0,  # ...przez tyle sekund i Królowa wraca na nici
	"fiber": 5,
	"glowmoss": 2,
}
const DEN_HEIGHT := 17.0
const HIT_UNDER_STRING := 6.0  # skok nie ratuje: nić spada z góry
const STRINGS := preload("res://scripts/expedition/queen_strings.gd")
const SCYTHE := preload("res://scripts/expedition/queen_scythe.gd")

var state: State = State.ASLEEP
var stabs := 0
var casts := 0
var drops := 0
var plucks := 0  # fale strun, które spadły
var sweeps := 0  # pełne obroty Kosy
## Trafienia gracza każdym z ataków (dla testu).
var landed := {"stab": 0, "threads": 0, "drop": 0, "strings": 0, "scythe": 0}

var _den := Vector3.ZERO
var _timer := 0.0
var _t := 0.0
var _away := 0.0
var _left := 0
var _next := 0
var _aim := Vector3.ZERO
var _from := Vector3.ZERO
var _closed := 1.0
var _duck := 0.0
var _hang: MeshInstance3D
var _veil: MeshInstance3D
var _inside: MeshInstance3D
var _dim: ShaderMaterial
var _lines: MeshInstance3D
var _paths := []  # nici na ziemi: listy punktów
var _lines_left := 0.0
var _lines_live := false
var _lines_mark: StandardMaterial3D
var _strings: Array[STRINGS] = []  # dwie fale: pierwsza i w poprzek
var _falling: Array[STRINGS] = []  # te, które właśnie grożą
var _more_waves := 0
var _held_still := false
var _strings_lie := 0.0
var _strings_full := 1.0
var _scythe: SCYTHE
var _scythe_full := 1.0
var _scythe_time := 1.0
var _swept := 0.0
var _cut := false  # ten obrót już trafił
var _again := false
var _spin_feet := []  # stopy względem ciała na czas obrotu
var _spin_yaw := 0.0


func _ready() -> void:
	max_health = TUNE["health"]
	super._ready()
	_dress_for_sleep(true)


func scan_id() -> StringName:
	return &"spider_queen"


func scan_name() -> String:
	return "Spider Queen"


func awake() -> bool:
	return state != State.ASLEEP and state != State.LEAVE


## Czuły punkt jest dopiero po rozchyleniu fałd.
func crit_spot() -> Array:
	return [_core, Vector3.ZERO, SHAPES.QUEEN_CORE_R * 1.1] if _closed < 0.5 else []


func _build() -> void:
	_capsule(2.3, 2.6, 11.4)
	_make_rig("queen", SpiderRig.queen_points(), SHAPES.QUEEN_THICK, SHAPES.QUEEN_CORE)
	rig.stride = 1.7
	rig.step_time = 0.34
	rig.step_lift = 1.3
	_veil = _add_mesh("queen_veil")
	_veil.custom_aabb = AABB(Vector3(-8, -1, -8), Vector3(16, 15, 16))
	_inside = _add_mesh("queen_core")
	_hang = MeshInstance3D.new()
	_hang.name = "Hang"
	_hang.mesh = SHAPES.part("queen_hang")
	_hang.top_level = true
	add_child(_hang)
	_lines = MeshInstance3D.new()
	_lines.top_level = true
	_lines.visible = false
	add_child(_lines)
	_lines_mark = StandardMaterial3D.new()
	_lines_mark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lines_mark.albedo_color = MARK
	for i in 2:
		var wave := STRINGS.new()
		add_child(wave)
		_strings.append(wave)
	_scythe = SCYTHE.new()
	add_child(_scythe)


## Miejsce, nad którym wisi (środek korony nici).
func hang_at(at: Vector3, yaw: float) -> void:
	_den = at
	settle(at, yaw)
	_sway(0.0)


func _dress_for_sleep(on: bool) -> void:
	_hang.visible = on
	_model.visible = not on
	_set_closed(1.0)


func _set_closed(k: float) -> void:
	_closed = clampf(k, 0.0, 1.0)
	_veil.set("blend_shapes/closed", smoothstep(0.0, 1.0, _closed))
	# Worek świeci tylko wtedy, gdy da się go trafić: pod zamkniętymi fałdami jest przygaszony.
	var glow := _inside.mesh.surface_get_material(1) as ShaderMaterial
	_inside.set_surface_override_material(1, _dim_core(glow) if _closed >= 0.5 else null)
	if _closed >= 0.5 and has_meta(&"head_spot"):  # worek zasłonięty: czułego punktu nie ma
		var old: Variant = get_meta(&"head_spot")
		remove_meta(&"head_spot")
		if is_instance_valid(old):
			(old as Node).queue_free()


func _dim_core(glow: ShaderMaterial) -> ShaderMaterial:
	if _dim == null:
		_dim = glow.duplicate() as ShaderMaterial
		_dim.set_shader_parameter("bright", SHAPES.WEB_CORE_DEEP)
		_dim.set_shader_parameter("deep", Color.BLACK)
		_dim.set_shader_parameter("glow", 0.25)
	return _dim


func trap(_seconds := 4.0) -> bool:
	return false


func stun(seconds := 3.0) -> void:
	if awake() and state in [State.WALK, State.STUCK]:
		super.stun(seconds * 0.4)


func take_hit(amount: float, from := Vector3.INF) -> bool:
	if dead or state == State.LEAVE:
		last_hit_point = Vector3.INF
		return false
	if state == State.ASLEEP:
		wake()
	return super.take_hit(amount, from)


func wake() -> void:
	if state != State.ASLEEP:
		return
	_to(State.SHAKE, TUNE["shake"])
	Sfx.play(&"roar", global_position)


func _to(next: State, seconds: float) -> void:
	state = next
	_timer = seconds


func attack_tell() -> float:
	match state:
		State.STAB_UP:
			return clampf(1.0 - _timer / _stab_wait(), 0.0, 1.0)
		State.HOVER:
			return clampf(1.0 - _timer / float(TUNE["hover"]), 0.0, 1.0)
		State.DROP:
			return 1.0
		State.THREADS:
			return clampf(1.0 - _timer / float(TUNE["threads_windup"]), 0.0, 1.0)
		State.STRINGS:
			return clampf(1.0 - _timer / _strings_full, 0.0, 1.0)
		State.STRINGS_FALL, State.SWEEP:
			return 1.0
		State.SCYTHE:
			return clampf(1.0 - _timer / _scythe_full, 0.0, 1.0)
	return -1.0


func attack_zone() -> Array:
	match state:
		State.STAB_UP:
			return [_aim, TUNE["stab_radius"]]
		State.HOVER, State.DROP:
			return [global_position - Vector3(0, _lift, 0), TUNE["drop_radius"]]
		State.SCYTHE, State.SWEEP:
			return [_scythe.center, TUNE["scythe_radius"]]
	return []


func _stab_wait() -> float:
	return _tell_time(TUNE["stab_first"] if _left == int(TUNE["stab_count"]) else TUNE["stab_next"])


func _physics_process(delta: float) -> void:
	_t += delta
	_stun = maxf(0.0, _stun - delta)
	var player := _player()
	_tick_lines(player, delta)
	_tick_strings(delta)
	if dead:
		_walk(Vector3.ZERO, delta)
		return
	if player == null:
		return
	var to := _flat(player.global_position - global_position)
	if state == State.ASLEEP:
		_sway(0.02)
		if to.length() < float(TUNE["notice"]):
			wake()
		return
	_timer -= delta
	var move := Vector3.ZERO
	_duck = move_toward(_duck, 1.5 if state == State.STUCK else 0.0, delta * 3.0)
	_slump = _duck
	if awake() and state != State.SHAKE:
		_away = _away + delta if _flat(player.global_position - home).length() > home_radius + float(TUNE["leave_far"]) else 0.0
		if _away > float(TUNE["leave_time"]) and state in [State.WALK, State.STUCK]:
			_leave()
	match state:
		State.SHAKE:
			_sway(0.02 + 0.05 * (1.0 - _timer / float(TUNE["shake"])))
			if _timer <= 0.0:
				_fall()
		State.FALL:
			_lift = DEN_HEIGHT * 0.15 * maxf(_timer, 0.0) / float(TUNE["fall"])
			if _timer <= 0.0:
				_land(player, false)
		State.OPEN:
			_turn_to(player.global_position, delta, float(TUNE["turn"]) * 2.0)
			_set_closed(_timer / float(TUNE["open"]))
			if _timer <= 0.0:
				_to(State.WALK, TUNE["pause"])
		State.WALK:
			_turn_to(player.global_position, delta, TUNE["turn"])
			if is_stunned():
				_timer = maxf(_timer, 0.2)
			elif to.length() > 6.5:
				move = to.normalized() * float(TUNE["speed"])
			elif to.length() < 4.0:  # gracz pod fałdami: odsuwa się, żeby go widzieć
				move = -to.normalized() * float(TUNE["speed"]) * 0.7
			if _timer <= 0.0:
				_choose(player, to.length())
		State.STAB_UP:
			_turn_to(player.global_position, delta, float(TUNE["turn"]) * 1.5)
			var k := attack_tell()
			if k < float(TUNE["stab_aim_until"]):
				_aim = _aim.lerp(player.global_position, 1.0 - exp(-delta * 9.0))
				_aim = rig.reach_to(SHAPES.QUEEN_ARM, Vector3(_aim.x, _ground(_aim.x, _aim.z), _aim.z))
			_show_mark(_aim, TUNE["stab_radius"], k)
			# Zamach: ramię unosi się nad cel, a kolec podwija się pod drugi staw.
			var arm := rig.legs[SHAPES.QUEEN_ARM]
			arm["held"] = _from.lerp(_raised(), smoothstep(0.0, 0.8, k))
			arm["bend"] = smoothstep(0.0, 0.8, k)
			if _timer <= 0.0:
				_from = arm["held"]
				_to(State.STAB, TUNE["stab_time"])
		State.STAB:
			var arm := rig.legs[SHAPES.QUEEN_ARM]
			var k := clampf(1.0 - _timer / float(TUNE["stab_time"]), 0.0, 1.0)
			arm["held"] = _from.lerp(_aim, k)
			arm["bend"] = 1.0 - k
			if _timer <= 0.0:
				_stab(player)
		State.STUCK:
			if _timer <= 0.0:
				_free_arm()
				_to(State.WALK, TUNE["pause"])
		State.THREADS:
			_turn_to(player.global_position, delta, 0.4)
			_lines_mark.albedo_color = MARK.lerp(Color.WHITE, 0.3 + 0.3 * sin(_t * 18.0))
			if _timer <= 0.0:
				_shoot_lines(player)
				_to(State.WALK, TUNE["pause"])
		State.STRINGS:
			var k := attack_tell()
			if _timer > float(TUNE["strings_hold"]):
				_turn_to(player.global_position, delta, 0.4)
				rig.legs[SHAPES.QUEEN_ARM]["held"] = _from.lerp(_pluck_point(10.0), smoothstep(0.0, 0.45, k))
				for wave in _falling:
					wave.tell(k)
			elif not _held_still:
				_hold_still()
			if _timer <= 0.0:
				_from = rig.legs[SHAPES.QUEEN_ARM]["held"]
				HitFx.set_tell(_model, 0.0)
				_to(State.STRINGS_FALL, TUNE["strings_fall"])
			else:
				if _held_still:
					return  # zastygła: ani kroku, ani obrotu
		State.STRINGS_FALL:
			var k := clampf(1.0 - _timer / float(TUNE["strings_fall"]), 0.0, 1.0)
			rig.legs[SHAPES.QUEEN_ARM]["held"] = _from.lerp(_pluck_point(2.5), k)
			for wave in _falling:
				wave.fall(k)
			if _timer <= 0.0:
				_land_strings(player)
		State.SCYTHE:
			var k := attack_tell()
			if _timer > float(TUNE["strings_hold"]):
				_yaw = rotate_toward(_yaw, _spin_yaw, float(TUNE["turn"]) * 3.0 * delta)
				_scythe.tell(k)
				_pull_arm(smoothstep(0.0, 0.6, k))
			elif not _held_still:
				_scythe.tell(1.0)
				_hold_still()
			if _timer <= 0.0:
				_start_sweep()
			elif _held_still:
				return
		State.SWEEP:
			_sweep(player)
		State.RISE:
			var k := smoothstep(0.0, 1.0, 1.0 - _timer / float(TUNE["rise"]))
			_set_closed(k * 1.4)
			_lift = float(TUNE["drop_height"]) * k * k
			rig.dangling = k > 0.25
			if _timer <= 0.0:
				_to(State.HOVER, TUNE["hover"])
		State.HOVER:
			if _timer > float(TUNE["hover_lock"]):
				move = to.limit_length(1.0) * float(TUNE["hover_speed"])
			_show_mark(global_position - Vector3(0, _lift, 0), TUNE["drop_radius"], attack_tell())
			if _timer <= 0.0:
				_to(State.DROP, TUNE["drop"])
		State.DROP:
			var k := clampf(1.0 - _timer / float(TUNE["drop"]), 0.0, 1.0)
			_lift = float(TUNE["drop_height"]) * (1.0 - k * k)
			if _timer <= 0.0:
				_land(player, true)
		State.LEAVE:
			var k := smoothstep(0.0, 1.0, 1.0 - _timer / 1.6)
			_set_closed(k * 1.4)
			rig.dangling = k > 0.25
			_lift = 26.0 * k * k
			if _timer <= 0.0:
				_sleep_again()
				return
	_walk(move, delta)


## Kołysanie wiszącego kokonu; obrót wokół miejsca, w którym zbiegają się nici.
func _sway(much: float) -> void:
	var quick := 1.1 if much < 0.025 else 13.0
	var top := _den + Vector3(0, DEN_HEIGHT, 0)
	var turn := Basis(Vector3.RIGHT, much * sin(_t * quick)) * Basis(Vector3.BACK, much * cos(_t * quick * 0.83))
	_hang.global_transform = Transform3D(turn * Basis(Vector3.UP, _yaw), top - turn * Vector3(0, DEN_HEIGHT, 0))


## Nici pękają: kokon znika w strzępach, Królowa spada zamknięta, z nogami złożonymi pod fałdami.
func _fall() -> void:
	Effects.burst(get_parent(), global_position + Vector3(0, 11.0, 0), Color(0.95, 0.88, 0.95), 60)
	Effects.burst(get_parent(), global_position + Vector3(0, 5.0, 0), Color(0.95, 0.88, 0.95), 60)
	Sfx.play(&"snap", global_position)
	_dress_for_sleep(false)
	rig.plant(0.45)
	_to(State.FALL, TUNE["fall"])


func _land(player: Player, hurts: bool) -> void:
	_lift = 0.0
	_mark.visible = false
	rig.dangling = false
	_y = _ground(global_position.x, global_position.z)
	rig.body.origin = Vector3(global_position.x, _y, global_position.z)
	rig.plant(0.6)
	Sfx.play(&"boom", global_position)
	for k in 6:
		var p := rig.body.origin + Vector3(cos(k * TAU / 6.0), 0, sin(k * TAU / 6.0)) * 3.5
		Effects.burst(get_parent(), Vector3(p.x, _ground(p.x, p.z) + 0.3, p.z), Color(0.6, 0.45, 0.8), 14)
	if hurts:
		drops += 1
		if _flat(player.global_position - global_position).length() < float(TUNE["drop_radius"]) and player.global_position.y - _y < 4.0:
			landed["drop"] += 1
			if _hurt(player, TUNE["drop_damage"]):
				player.knockback(rig.body.origin, 13.0)
		# Po spadku stoi chwilę z otwartymi fałdami: czas na strzał w worek.
		create_tween().tween_method(_set_closed, 1.0, 0.0, 0.5)
		_to(State.STUCK, TUNE["after_drop"])
	else:
		_to(State.OPEN, TUNE["open"])


## Ataki na zmianę, co czwarty to struny. Z bliska na zmianę szczudło i Kosa. Spadek dochodzi od połowy zdrowia. Kto trzyma się z daleka, ma struny częściej.
func _choose(player: Player, far: float) -> void:
	if not _may_attack():
		_timer = 0.3
		return
	var angry := health < max_health * float(TUNE["drop_below"])
	var away := far >= float(TUNE["stab_from"])
	_next += 1
	var turn := _next % 4
	if turn == 3 and angry:
		_to(State.RISE, TUNE["rise"])
		Sfx.play(&"dash", global_position)
	elif turn == 1 or (turn == 3 and away):
		_start_strings(player)
	elif turn == 3 or away:
		_draw_lines(player)
		_to(State.THREADS, _tell_time(TUNE["threads_windup"]))
		Sfx.play(&"throw", global_position)
	elif turn == 0:
		_start_scythe(player)
	else:
		_left = TUNE["stab_count"]
		_from = rig.legs[SHAPES.QUEEN_ARM]["foot"]
		_aim = rig.reach_to(SHAPES.QUEEN_ARM, player.global_position)
		_to(State.STAB_UP, _stab_wait())
		Sfx.play(&"dash", global_position, 0.1)


func _raised() -> Vector3:
	return _aim.lerp(rig.body.origin, 0.25) + Vector3(0, 6.5, 0)


func _stab(player: Player) -> void:
	stabs += 1
	_left -= 1
	_mark.visible = false
	Sfx.play(&"snap", _aim)
	Effects.burst(get_parent(), _aim + Vector3(0, 0.3, 0), Color(0.6, 0.45, 0.8), 22)
	if _flat(player.global_position - _aim).length() < float(TUNE["stab_radius"]) + 0.3 and absf(player.global_position.y - _aim.y) < 2.0:
		landed["stab"] += 1
		if _hurt(player, TUNE["stab_damage"]):
			player.knockback(_aim, 6.0)
	if _left > 0:
		_from = _aim
		_to(State.STAB_UP, _stab_wait())
	else:
		_to(State.STUCK, TUNE["stuck"])


func _free_arm() -> void:
	_free_feet()
	_scythe.visible = false
	_mark.visible = false
	rig.legs[SHAPES.QUEEN_ARM]["held"] = Vector3.INF
	rig.legs[SHAPES.QUEEN_ARM]["bend"] = 0.0


# --- Nici ------------------------------------------------------------------------------------------------

## Wachlarz nici po ziemi: najpierw czerwony ślad, potem ten sam kształt staje się jedwabiem.
func _draw_lines(player: Player) -> void:
	casts += 1
	_paths.clear()
	_lines_live = false
	_lines_left = 0.0
	var base := _flat(player.global_position - global_position).normalized()
	var n: int = TUNE["threads"]
	for k in n:
		var dir := base.rotated(Vector3.UP, (k - (n - 1) * 0.5) * float(TUNE["threads_fan"]))
		var points := []
		for j in 12:
			var p := global_position + dir * lerpf(2.5, TUNE["threads_long"], j / 11.0)
			points.append(Vector3(p.x, _ground(p.x, p.z) + 0.1, p.z))
		_paths.append(points)
	_lines.mesh = _lines_mesh()
	_lines.global_transform = Transform3D.IDENTITY
	_lines.material_override = _lines_mark
	_lines.visible = true


## Lekka siatka nici (graniastosłupy o pięciu bokach): powstaje w trakcie walki, więc nie może zaciąć gry.
func _lines_mesh() -> ArrayMesh:
	const R := 0.075
	var v := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for points: Array in _paths:
		var side := ((points[-1] as Vector3) - (points[0] as Vector3)).cross(Vector3.UP).normalized()
		for j in points.size():
			var thin := 0.15 if j == points.size() - 1 else 1.0
			for k in 5:
				var a := k * TAU / 5.0
				var out := side * cos(a) + Vector3.UP * sin(a)
				if j > 0:
					var at := v.size()
					var next := at - k + (k + 1) % 5
					ix.append_array([at - 5, at, next - 5, next - 5, at, next])
				v.append((points[j] as Vector3) + out * R * thin)
				normals.append(out)
				colors.append(SHAPES.SILK)
				uv.append(Vector2(R, 0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	m.surface_set_material(0, _veil.mesh.surface_get_material(0))
	return m


func _shoot_lines(player: Player) -> void:
	_lines.material_override = null
	_lines_live = true
	_lines_left = TUNE["threads_stay"]
	Sfx.play(&"snap", global_position)
	if on_lines(player.global_position):
		landed["threads"] += 1
		_hurt(player, TUNE["threads_damage"])


## Czy ten punkt dotyka którejś nici na ziemi; skok ponad nią wystarczy.
func on_lines(at: Vector3) -> bool:
	for points: Array in _paths:
		for j in points.size() - 1:
			if Geometry3D.get_closest_point_to_segment(at, points[j], points[j + 1]).distance_to(at) < float(TUNE["threads_width"]):
				return true
	return false


func _tick_lines(player: Player, delta: float) -> void:
	if not _lines_live:
		return
	_lines_left -= delta
	if _lines_left <= 0.0 or dead:
		_lines_live = false
		_lines.visible = false
		return
	if player and on_lines(player.global_position):
		player.slow(TUNE["threads_slow"], 0.2)


# --- Struny ----------------------------------------------------------------------------------------------

func _start_strings(player: Player) -> void:
	var left := health / max_health
	var grid := left < float(TUNE["strings_grid_below"])
	_more_waves = 1 if not grid and left < float(TUNE["strings_two_below"]) else 0
	_falling.clear()
	_from = rig.legs[SHAPES.QUEEN_ARM]["foot"]
	var angle := randf() * PI
	_spread(_strings[0], player, angle, TUNE["strings_grid_gap"] if grid else TUNE["strings_gap"])
	if grid:
		_spread(_strings[1], player, _across(angle), TUNE["strings_grid_gap"])
	_tell_strings(TUNE["strings_grid"] if grid else TUNE["strings_windup"])


## Kąt drugiej fali: w poprzek pierwszej, od 55 do 125 stopni.
func _across(angle: float) -> float:
	return angle + deg_to_rad(randf_range(55.0, 125.0))


func _spread(wave: STRINGS, player: Player, angle: float, gaps: Vector2) -> void:
	wave.setup(Vector3(home.x, _ground(home.x, home.z), home.z), home_radius + 2.6, _ground, _veil.mesh.surface_get_material(0))
	wave.spread(player.global_position, angle, gaps, TUNE["strings_half"])
	_falling.append(wave)


func _tell_strings(seconds: float) -> void:
	_held_still = false
	_strings_full = _tell_time(seconds)
	_to(State.STRINGS, _strings_full)
	Sfx.play(&"throw", global_position)


## Wspólny sygnał „teraz”: Królowa zastyga, czerwona krawędź na ciele, nici bieleją, krótki dźwięk.
func _hold_still() -> void:
	_held_still = true
	HitFx.set_tell(_model, 1.0)
	Effects.burst(get_parent(), _core.global_position, MARK, 14)
	Sfx.play(&"snap", global_position)
	for wave in _falling:
		wave.tighten()


## Punkt, do którego sięga ramię, gdy szarpie nici: obok ciała, `up` metrów nad ziemią.
func _pluck_point(up: float) -> Vector3:
	var side := signf(float(rig.legs[SHAPES.QUEEN_ARM]["home"].x))
	return rig.body * Vector3(4.5 * side, up, 2.5)


func _land_strings(player: Player) -> void:
	plucks += _falling.size()
	Sfx.play(&"boom", player.global_position)
	var struck := false
	for wave in _falling:
		wave.land()
		for p in wave.near(player.global_position, 3):
			Effects.burst(get_parent(), p, Color(0.62, 0.48, 0.85), 14)
		struck = struck or wave.covers(player.global_position, 0.25)
	if struck and player.global_position.y - _ground(player.global_position.x, player.global_position.z) < HIT_UNDER_STRING:
		landed["strings"] += 1
		_hurt(player, TUNE["strings_damage"])
	_falling.clear()
	_strings_lie = TUNE["strings_lie"]
	if _more_waves > 0:
		_more_waves -= 1
		_from = rig.legs[SHAPES.QUEEN_ARM]["held"]
		_spread(_strings[1], player, _across(_strings[0].angle), TUNE["strings_gap"])
		_tell_strings(TUNE["strings_again"])
	else:
		_free_arm()
		_to(State.WALK, TUNE["pause"])


## Liny, które już spadły, po chwili znikają.
func _tick_strings(delta: float) -> void:
	if _strings_lie <= 0.0:
		return
	_strings_lie -= delta
	if _strings_lie <= 0.0:
		for wave in _strings:
			if not wave in _falling:
				wave.clear()


func _drop_strings() -> void:
	_falling.clear()
	_strings_lie = 0.0
	for wave in _strings:
		wave.clear()
	HitFx.set_tell(_model, 0.0)


# --- Kosa ------------------------------------------------------------------------------------------------

func _start_scythe(player: Player) -> void:
	var to := _flat(player.global_position - global_position)
	var way := 1.0 if randf() < 0.5 else -1.0
	var toward := Vector2(to.x, to.z).angle()
	_scythe.lay(rig.body.origin, TUNE["scythe_radius"], _ground)
	_scythe.aim(toward - way * deg_to_rad(float(TUNE["scythe_from"])), way)
	_spin_yaw = PI * 0.5 - toward  # przodem do gracza
	_again = health < max_health * float(TUNE["scythe_twice_below"])
	_scythe_time = TUNE["scythe_time"]
	_tell_scythe(TUNE["scythe_windup"])


func _tell_scythe(seconds: float) -> void:
	_from = rig.legs[SHAPES.QUEEN_ARM]["held"] if rig.legs[SHAPES.QUEEN_ARM]["held"] != Vector3.INF else rig.legs[SHAPES.QUEEN_ARM]["foot"]
	_held_still = false
	_scythe_full = _tell_time(seconds)
	_to(State.SCYTHE, _scythe_full)
	Sfx.play(&"dash", global_position)


## Czubek ramienia nisko nad ziemią, pod tym kątem. Przy ścianie nie wspina się po niej.
func _blade(angle: float) -> Vector3:
	var out := Vector2.from_angle(angle) * (float(TUNE["scythe_radius"]) - 0.3)
	var p := _scythe.center + Vector3(out.x, 0, out.y)
	p.y = minf(_ground(p.x, p.z), _scythe.center.y + 1.0) + 0.45
	return p


func _pull_arm(k: float) -> void:
	var arm := rig.legs[SHAPES.QUEEN_ARM]
	arm["held"] = _from.lerp(_blade(_scythe.start), k) + Vector3(0, 1.5 * sin(PI * k), 0)
	arm["bend"] = maxf(float(arm["bend"]), 1.5 * k)


## Stopy zostają przy ciele i kręcą się razem z nim, jak wrzeciono.
func _start_sweep() -> void:
	HitFx.set_tell(_model, 0.0)
	_yaw = _spin_yaw
	_swept = 0.0
	_cut = false
	_spin_feet.clear()
	var turned := Basis(Vector3.UP, _yaw)
	for leg in rig.legs:
		_spin_feet.append(turned.inverse() * ((leg["foot"] as Vector3) - _scythe.center))
	_to(State.SWEEP, _scythe_time)
	Sfx.play(&"throw", global_position)


func _sweep(player: Player) -> void:
	var before := _swept
	_swept = TAU * pow(clampf(1.0 - _timer / _scythe_time, 0.0, 1.0), float(TUNE["scythe_ease"]))
	_yaw = _spin_yaw - _scythe.way * _swept
	var turned := Basis(Vector3.UP, _yaw)
	for i in rig.legs.size():
		var leg := rig.legs[i]
		if i == SHAPES.QUEEN_ARM:
			leg["held"] = _blade(_scythe.start + _scythe.way * _swept)
			continue
		var p := _scythe.center + turned * (_spin_feet[i] as Vector3)
		leg["held"] = Vector3(p.x, minf(_ground(p.x, p.z), _scythe.center.y + 1.0) + 0.1, p.z)
	_scythe.sweep(_swept)
	_cut_player(player, before)
	if _timer > 0.0:
		return
	sweeps += 1
	_yaw = wrapf(_yaw, -PI, PI)
	_free_feet()
	if _again:
		_again = false
		if health < max_health * float(TUNE["scythe_fast_below"]):
			_scythe_time = TUNE["scythe_fast_time"]
		_scythe.aim(_scythe.start, -_scythe.way)
		_tell_scythe(TUNE["scythe_again"])
	else:
		_scythe.visible = false
		Sfx.play(&"snap", rig.legs[SHAPES.QUEEN_ARM]["held"])
		_to(State.STUCK, TUNE["scythe_stuck"])


## Ramię rani tam, gdzie właśnie przechodzi (0,45 m na boki), i tylko tego, kto ma stopy nisko.
func _cut_player(player: Player, before: float) -> void:
	var at := player.global_position
	var far := _flat(at - _scythe.center).length()
	if _cut or far > float(TUNE["scythe_radius"]) + 0.2 or at.y - _ground(at.x, at.z) > float(TUNE["scythe_high"]):
		return
	var where := _scythe.progress_of(at)
	var wide := 0.45 / maxf(far, 1.0)
	if where < before - wide or where > _swept + wide:
		return
	_cut = true
	landed["scythe"] += 1
	if _hurt(player, TUNE["scythe_damage"]):
		player.knockback(_scythe.center, 9.0)


func _free_feet() -> void:
	if _spin_feet.is_empty():
		return
	_spin_feet.clear()
	for i in rig.legs.size():
		if i != SHAPES.QUEEN_ARM:
			rig.legs[i]["held"] = Vector3.INF


# --- Odejście, śmierć ---------------------------------------------------------------------------------------

func _leave() -> void:
	_free_arm()
	_drop_strings()
	_away = 0.0
	_to(State.LEAVE, 1.6)


func _sleep_again() -> void:
	health = max_health
	_lift = 0.0
	_slump = 0.0
	_duck = 0.0
	_next = 0
	rig.dangling = false
	settle(_den, _yaw)
	_sway(0.0)
	_dress_for_sleep(true)
	state = State.ASLEEP


func _die() -> void:
	if not _hang.visible:
		_free_arm()
	else:  # zabita jednym strzałem jeszcze jako kokon
		_dress_for_sleep(false)
	rig.dangling = false
	_lift = 0.0
	_lines.visible = false
	_drop_strings()
	super._die()
	defeated.emit()


func _fall_depth() -> float:
	return 2.6


## Łup przy każdym zwycięstwie; Sporekin jako sojusznik zapisuje się raz (sam sojusznik dojdzie później).
func _drop() -> void:
	var entries := [Pickup.entry_for(&"mycelium_fiber", TUNE["fiber"])]
	for i in int(TUNE["glowmoss"]):
		entries.append(Pickup.entry_for(&"sample_glowmoss", 1))
	for i in entries.size():
		var pickup := Pickup.new()
		pickup.setup(entries[i])
		get_parent().add_child(pickup)
		var a := i * TAU / entries.size()
		var p := global_position + Vector3(cos(a), 0, sin(a)) * 2.0
		pickup.global_position = Vector3(p.x, _ground(p.x, p.z), p.z)
	GameState.add_upgrade(&"sporekin_ally")

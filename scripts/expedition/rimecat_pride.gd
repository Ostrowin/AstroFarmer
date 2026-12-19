class_name RimecatPride
extends Node
## Rimecat Pride (boss Mroźnych Szczytów, kocioł na szczycie, 3 fazy): gdy gracz wejdzie do kotła, z zamieci wychodzą
## cztery Rimecaty i krążą wokół niego; co 2-3,5 s jeden skacze (najchętniej ten, na którego gracz nie patrzy).
## Po trzech pokonanych wchodzi matka Hoarfrost (faza 2: wycie zagęszcza śnieżycę, szarże, cięcia; faza 3: lodowy
## pancerz). Ciepłe szczeliny w kotle: kocury nie skaczą w nie, a matkę pozbawiają pancerza.

signal started
signal matriarch_entered
signal defeated

const CATS := 4
const CAT_KILLS := 3
const ATTACK_GAP := Vector2(2.0, 3.4)
const HOWL_SECONDS := 8.0
## Skacze tylko kocur, który jest blisko gracza (dalsze najpierw podchodzą).
const MAX_LEAP := 14.0

var arena_center := Vector3.ZERO
var arena_radius := 24.0
var ground: Callable
var level: Node3D
var player: Player
var vents: Array = []
var weather: Node
var cats: Array[Rimecat] = []
var matriarch: Hoarfrost
## 0 = czeka na gracza, 1 = kocury, 2 = matka, 3 = pokonane.
var phase := 0
var kills := 0
var attacks := 0

var _timer := 2.5


func awake() -> bool:
	return phase == 1 or phase == 2


## Pasek życia: w fazie 1 stado (suma życia kocurów), potem matka.
func health_fraction() -> float:
	if phase == 2 and matriarch and is_instance_valid(matriarch):
		return matriarch.health / matriarch.max_health
	var total := 0.0
	for c in cats:
		if is_instance_valid(c) and not c.dead:
			total += c.health
	return total / (CATS * 60.0)


func title() -> String:
	return "Hoarfrost" if phase == 2 else "Rimecat Pride"


## Ciepłe miejsce (szczelina z żarem): kocury tam nie skaczą, matka traci pancerz.
func warm_at(p: Vector3) -> bool:
	for v in vents:
		if is_instance_valid(v) and (v as HeatSource).warms(p):
			return true
	return false


func _process(delta: float) -> void:
	if player == null:
		return
	if phase == 0:
		if Vector2(player.global_position.x - arena_center.x, player.global_position.z - arena_center.z).length() < arena_radius - 3.0:
			start()
		return
	if phase == 3:
		return
	cats = cats.filter(func(c: Rimecat) -> bool: return is_instance_valid(c) and not c.dead)
	if phase == 1 and kills >= CAT_KILLS:
		_enter_matriarch()
	_timer -= delta
	if _timer <= 0.0:
		_timer = randf_range(ATTACK_GAP.x, ATTACK_GAP.y)
		_pick_attacker()


func start() -> void:
	if phase != 0:
		return
	phase = 1
	var a0 := randf() * TAU
	for i in CATS:
		var a := a0 + TAU * i / CATS
		var at := player.global_position + Vector3(cos(a), 0, sin(a)) * 14.0
		_spawn_cat(at)
	started.emit()


func _spawn_cat(at: Vector3) -> Rimecat:
	var cat := Rimecat.new()
	cat.pride = self
	cat.ground_height = ground
	cat.circle_radius = randf_range(8.5, 11.5)
	level.add_child(cat)
	cat.global_position = Vector3(at.x, float(ground.call(at.x, at.z)), at.z)
	cat.killed.connect(func(_c: ForestCreature) -> void: kills += 1)
	cats.append(cat)
	return cat


## Skacze ten, na którego gracz nie patrzy (jeśli taki jest), inaczej dowolny wolny.
func _pick_attacker() -> void:
	var free: Array[Rimecat] = []
	var unseen: Array[Rimecat] = []
	var look := Vector3.FORWARD
	if player.camera:
		look = -player.camera.global_basis.z
		look.y = 0.0
		look = look.normalized()
	for c in cats:
		if c.state != Rimecat.State.CIRCLE or c.is_stunned() or c.global_position.distance_to(player.global_position) > MAX_LEAP:
			continue
		free.append(c)
		var to := c.global_position - player.global_position
		to.y = 0.0
		if look.dot(to.normalized()) < 0.3:
			unseen.append(c)
	var pool := unseen if not unseen.is_empty() else free
	if pool.is_empty():
		return
	if pool.pick_random().attack():
		attacks += 1


func _enter_matriarch() -> void:
	phase = 2
	var away := Vector3(arena_center.x - player.global_position.x, 0, arena_center.z - player.global_position.z).normalized()
	if away == Vector3.ZERO:
		away = Vector3.FORWARD
	var at := arena_center + away * (arena_radius - 4.0)
	matriarch = Hoarfrost.new()
	matriarch.pride = self
	matriarch.ground_height = ground
	level.add_child(matriarch)
	matriarch.global_position = Vector3(at.x, float(ground.call(at.x, at.z)), at.z)
	matriarch.enter(player.global_position)
	matriarch.howled.connect(_on_howl)
	matriarch.defeated.connect(_on_defeated)
	matriarch_entered.emit()


## Wycie: śnieżyca gęstnieje, ocalałe kocury zachodzą bliżej, z boków.
func _on_howl() -> void:
	if weather and weather.has_method("howl"):
		weather.call("howl", HOWL_SECONDS)
	for c in cats:
		c.circle_radius = randf_range(6.5, 8.5)


func _on_defeated() -> void:
	phase = 3
	for c in cats:
		if is_instance_valid(c) and not c.dead:
			c.ember(player.global_position)  # bez matki stado ucieka i znika w zamieci
			get_tree().create_timer(Rimecat.FLEE_TIME).timeout.connect(func() -> void:
				if is_instance_valid(c):
					c.queue_free())
	defeated.emit()

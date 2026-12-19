class_name Hoarfrost
extends Rimecat
## Hoarfrost, matka stada (boss Mroźnych Szczytów, faza 2 i 3): to samo ciało co Rimecat, 1,65× większe, z koroną
## grzebieni. Wchodzi z zamieci i wyje: śnieżyca gęstnieje (8 s, widać ok. 10 m), ocalałe kocury zachodzą z boków.
## Szarżuje w linii (18), z bliska staje dęba (zapowiedź, brzuch odsłonięty: strzał w organ ciepła ×2) i tnie hakami
## (22). Poniżej 35% obrasta lodowym pancerzem (kule się odbijają, brzuch zakryty); pancerz kruszy żar: rzucony
## Thermal Pepper albo przejście przez ciepłą szczelinę (wabi się ją na szczelinę). Co ok. 20 s obrasta od nowa.

signal defeated
signal howled

enum Boss { ENTER, HOWL, CHASE, CHARGE, REAR, SLASH, STAGGER }

const MATRIARCH_MODEL := "hoarfrost"
const SCALE := 1.65
const HOWL_TIME := 1.8
const CHARGE_SPEED := 12.0
const CHARGE_TIME := 0.9
const CHARGE_DAMAGE := 18.0
const REAR_TIME := 1.0
const SLASH_DAMAGE := 22.0
const SLASH_RANGE := 3.4
const BELLY_MULT := 2.0
const ARMOR_BELOW := 0.35
const ARMOR_REGROW := 20.0
const STAGGER_TIME := 2.0

var boss: Boss = Boss.ENTER
var armored := false
var armor_breaks := 0
var howls := 0

var _btimer := 0.0
var _armor_node: Node3D
var _armor_unlocked := false
var _regrow := 0.0
var _charge_dir := Vector3.FORWARD
var _hit_once := false
var _enter_to := Vector3.ZERO


func _ready() -> void:
	max_health = 550.0
	super._ready()


func scan_id() -> StringName:
	return &"hoarfrost"


func scan_name() -> String:
	return "Hoarfrost"


func _model_name() -> String:
	return MATRIARCH_MODEL


func _model_scale() -> float:
	return SCALE


func _build() -> void:
	super._build()
	_armor_node = _body.find_child("Armor", true, false) as Node3D
	if _armor_node:
		_armor_node.visible = false
	_eyes.light_energy = 1.0


## Wejście z zamieci w stronę gracza (stado ustawia punkt startu i cel).
func enter(to: Vector3) -> void:
	_enter_to = to
	boss = Boss.ENTER


func is_rearing() -> bool:
	return boss == Boss.REAR


func take_hit(amount: float, from := Vector3.INF) -> bool:
	if dead:
		return false
	if armored:
		Effects.burst(get_parent(), global_position + Vector3(0, 1.2, 0), Color(0.75, 0.92, 1.0), 6)
		return false  # kule odbijają się od lodu
	if boss == Boss.REAR:
		GameState.learn(&"hoarfrost", "belly")
		amount *= BELLY_MULT
	var lethal := super.take_hit(amount, from)
	if not lethal and not _armor_unlocked and health <= max_health * ARMOR_BELOW:
		_armor_unlocked = true
		_set_armor(true)
	return lethal


## Żar: łamie lodowy pancerz (poza pancerzem: zwykłe obrażenia, nie ucieka jak małe kocury).
func ember(from: Vector3) -> void:
	if dead:
		return
	if armored:
		_break_armor()
	else:
		take_hit(6.0, from)


func _die() -> void:
	super._die()
	defeated.emit()


func _set_armor(on: bool) -> void:
	armored = on
	if _armor_node:
		_armor_node.visible = on
	if on:
		_regrow = 0.0
		Effects.burst(get_parent(), global_position + Vector3(0, 1.3, 0), Color(0.7, 0.9, 1.0), 30)
		GameState.learn(&"hoarfrost", "armor")


func _break_armor() -> void:
	if not armored:
		return
	armor_breaks += 1
	_set_armor(false)
	_regrow = ARMOR_REGROW
	boss = Boss.STAGGER
	_btimer = STAGGER_TIME
	Sfx.play(&"boom", global_position)
	Effects.burst(get_parent(), global_position + Vector3(0, 1.2, 0), Color(0.8, 0.95, 1.0), 44)
	GameState.learn(&"hoarfrost", "ember")


func _tick(delta: float, player: Player) -> void:
	var pp := player.global_position
	var to := _flat(pp - global_position)
	var dist := to.length()
	var moving := 0.0
	# Pancerz: odrasta po czasie; ciepła szczelina pod nią go kruszy.
	if _armor_unlocked and not armored and boss != Boss.STAGGER:
		_regrow -= delta
		if _regrow <= 0.0:
			_set_armor(true)
	if armored and pride and pride.has_method("warm_at") and bool(pride.call("warm_at", global_position)):
		_break_armor()
	match boss:
		Boss.ENTER:
			moving = _move_to(_enter_to, RUN_SPEED * 0.6, delta)
			_face(to, delta, 4.0)
			if moving == 0.0 or dist < 12.0:
				boss = Boss.HOWL
				_btimer = HOWL_TIME
				howls += 1
				Sfx.play(&"alarm", global_position)  # zastępczo: wycie (dźwięki robi autor)
				GameState.learn(&"hoarfrost", "howl")
				howled.emit()
		Boss.HOWL:  # głowa w górę, śnieżyca gęstnieje
			_face(to, delta, 3.0)
			_btimer -= delta
			_body.rotation.x = -0.35 * sin(PI * clampf(1.0 - _btimer / HOWL_TIME, 0.0, 1.0))
			_eyes.light_energy = 3.0
			if _btimer <= 0.0:
				_body.rotation.x = 0.0
				boss = Boss.CHASE
				_btimer = 1.0
		Boss.CHASE:
			_face(to, delta, 6.0)
			_eyes.light_energy = 1.0
			if dist < SLASH_RANGE:
				boss = Boss.REAR
				_btimer = REAR_TIME
			elif dist > 8.0:
				_btimer -= delta
				moving = _move_to(pp, RUN_SPEED * 0.7, delta)
				if _btimer <= 0.0:
					boss = Boss.CHARGE
					_btimer = CHARGE_TIME
					_charge_dir = to.normalized()
					_hit_once = false
					Sfx.play(&"dash", global_position)
			else:
				moving = _move_to(pp, RUN_SPEED * 0.6, delta)
		Boss.CHARGE:
			var step := _charge_dir * CHARGE_SPEED * delta
			var nx := global_position + step
			global_position = Vector3(nx.x, _ground(nx.x, nx.z), nx.z)
			moving = 1.0
			_btimer -= delta
			if not _hit_once and (pp + Vector3(0, 0.8, 0)).distance_to(global_position + Vector3(0, 1.0, 0)) < 2.4:
				_hit_once = true
				if _hurt(player, CHARGE_DAMAGE):
					player.knockback(global_position, 16.0)
			if _btimer <= 0.0:
				boss = Boss.CHASE
				_btimer = 2.5
		Boss.REAR:  # staje dęba: brzuch z organem ciepła odsłonięty
			_face(to, delta, 4.0)
			_btimer -= delta
			var k := 1.0 - _btimer / REAR_TIME
			_body.rotation.x = -0.6 * sin(PI * 0.5 * minf(k * 1.5, 1.0))
			for arm in _arms:
				arm.rotation.x = -1.2 * k
			if _btimer <= 0.0:
				boss = Boss.SLASH
				_btimer = 0.35
				if dist < SLASH_RANGE + 0.6 and _hurt(player, SLASH_DAMAGE):
					player.knockback(global_position, 10.0)
					var world := _world()
					if world and world.has_method("chill"):
						world.call("chill", CHILL)
		Boss.SLASH:
			_btimer -= delta
			_body.rotation.x = lerpf(_body.rotation.x, 0.0, minf(delta * 8.0, 1.0))
			if _btimer <= 0.0:
				_body.rotation.x = 0.0
				for arm in _arms:
					arm.rotation.x = 0.0
				boss = Boss.CHASE
				_btimer = 1.5
		Boss.STAGGER:  # pancerz pękł: zatacza się
			_btimer -= delta
			_body.rotation.z = sin(_t * 9.0) * 0.1
			if _btimer <= 0.0:
				_body.rotation.z = 0.0
				boss = Boss.CHASE
				_btimer = 1.0
	if boss != Boss.REAR and boss != Boss.SLASH and boss != Boss.HOWL:
		_animate(delta, moving)

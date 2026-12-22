extends Node3D
## Arena walki: ręczne porównywanie dashy, skoków, broni i zasad walki. Osobna scena, poza normalną grą; własny plik
## zapisu, więc nie rusza postępów gracza. Liczby do strojenia: CombatTuning (panel pod Tab, zapis user://combat_lab.json).
## Uruchom: Godot_v4.7.2-stable_win64.exe --path . res://scenes/levels/combat_lab.tscn

const SAVE := "user://combat_lab_game.json"
const HALF := 34.0
## Platformy do skoków: [środek, rozmiar, wysokość].
const PLATFORMS := [
	[Vector2(-12, -6), Vector2(5, 5), 1.2], [Vector2(-19, -8), Vector2(4, 4), 2.6], [Vector2(-25, -4), Vector2(4, 4), 4.2],
	[Vector2(-25, 5), Vector2(5, 5), 6.0], [Vector2(-17, 13), Vector2(3.5, 3.5), 3.4], [Vector2(14, 12), Vector2(2, 2), 3.0],
	[Vector2(8, -15), Vector2(2, 2), 3.0], [Vector2(20, -3), Vector2(2, 6), 3.0],
]
const ENEMIES := {
	&"rotling": {"name": "Rotling", "script": "res://scripts/expedition/rotling.gd", "count": 3},
	&"sporebat": {"name": "Sporebat", "script": "res://scripts/expedition/sporebat.gd", "count": 4},
	&"shardskipper": {"name": "Shardskipper", "script": "res://scripts/expedition/shardskipper.gd", "count": 3},
	&"rimecat": {"name": "Rimecat", "script": "res://scripts/expedition/rimecat.gd", "count": 2},
	&"mixed": {"name": "Mixed wave", "script": "", "count": 8},
}
const MIXED: Array[StringName] = [&"rotling", &"sporebat", &"shardskipper", &"rotling", &"sporebat", &"shardskipper", &"rimecat", &"rotling"]

var enemy_kind: StringName = &"rotling"
var frozen := false
var kills := 0
var feel: CombatFeel
var queue: AttackQueue
var tells: AttackTells

var _previous_save := ""
var _pounce := 0.0

@onready var player: CombatPlayer = $Player
@onready var weapons: CombatWeapons = $Player/Interaction
@onready var level: Node3D = $Level
@onready var hud: CombatLabHud = $HUD


func _ready() -> void:
	_previous_save = GameState.save_path
	GameState.save_path = SAVE
	GameState.new_game(1)
	GameState.start_run({})
	GameState.time_of_day = 0.42
	_build_level()
	player.global_position = Vector3(0, 0.1, 10)
	player.immortal = true
	player.tuning.load_saved()
	player.apply_tuning()
	player.charges = player.max_charges()
	feel = CombatFeel.new()
	feel.name = "Feel"
	add_child(feel)
	feel.setup(player)
	weapons.feel = feel
	weapons.hit_landed.connect(_count_kill)
	queue = AttackQueue.new()
	queue.name = "AttackQueue"
	add_child(queue)
	queue.setup(self)
	tells = AttackTells.new()
	tells.name = "AttackTells"
	add_child(tells)
	tells.setup(self)
	hud.setup(self)
	for x: float in [-4.0, 0.0, 4.0]:
		spawn_dummy(Vector3(x, 0, -6.0 if x == 0.0 else -4.0))
	for far: Vector3 in [Vector3(-3, 0, -22), Vector3(2, 0, -30)]:  # dla snajperki
		spawn_dummy(far)
	_warm_up()


## Po jednym rozpadzie każdego gatunku pod ziemią, przed kamerą: shadery kompilują się przy wczytywaniu, a nie przy
## pierwszej śmierci (za pierwszym razem na danym komputerze to kilka sekund na gatunek, potem są na dysku).
func _warm_up() -> void:
	tells.warm_up(Vector3(0, -6, 0))
	for kind: StringName in ENEMIES:
		if kind == &"mixed":
			continue
		var enemy := spawn(kind, Vector3(0, -6, 0))
		enemy.set_physics_process(false)
		enemy.remove_from_group("forest_creature")
		HitFx.flash(enemy.get("_model"))
		HitFx.take_corpse(enemy, self, enemy.global_position, CombatWeapons.style_for(enemy), 0.3)
		enemy.queue_free()


func _exit_tree() -> void:
	player.tuning.save()
	GameState.save_path = _previous_save
	Engine.time_scale = 1.0


func _count_kill(_amount: float, killed: bool, _at: Vector3) -> void:
	if killed:
		kills += 1


func _physics_process(delta: float) -> void:
	if player.global_position.y < -5.0:
		player.global_position = Vector3(0, 0.5, 10)
		player.velocity = Vector3.ZERO
	if player.health <= 1.0:
		hud.say("DOWN. Full health")
		player.heal(player.max_health)
	# Kocury skaczą na zmianę (w grze wybiera je stado).
	_pounce -= delta
	if _pounce <= 0.0 and not frozen:
		var cats := spawned().filter(func(e: Node) -> bool: return e is Rimecat and (e as Rimecat).state == Rimecat.State.CIRCLE)
		cats.shuffle()
		for cat: Rimecat in cats:
			if cat._may_attack() and cat.attack():
				_pounce = 1.8
				break


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_V:
			player.tuning.cycle("dash")
			refresh("Dash: " + CombatTuning.title("dash", player.tuning.dash))
		KEY_B:
			player.tuning.cycle("jump")
			refresh("Jump: " + CombatTuning.title("jump", player.tuning.jump))
		KEY_G:
			spawn_wave()
		KEY_H:
			var ids := ENEMIES.keys()
			enemy_kind = ids[(ids.find(enemy_kind) + 1) % ids.size()]
			refresh("Enemies: " + String(ENEMIES[enemy_kind]["name"]))
		KEY_K:
			clear()
		KEY_N:
			set_frozen(not frozen)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("inventory"):
		hud.toggle_panel()
		get_viewport().set_input_as_handled()


## Po zmianie wariantu: nowe liczby u gracza, pełne ładunki dasha, odświeżony panel.
func refresh(message := "") -> void:
	player.apply_tuning()
	player.charges = player.max_charges()
	if message != "":
		hud.say(message)
	hud.rebuild()


# --- Wrogowie ---------------------------------------------------------------------

func spawn_dummy(at: Vector3) -> TrainingDummy:
	var dummy := TrainingDummy.new()
	level.add_child(dummy)
	dummy.global_position = at
	return dummy


func spawn_wave() -> void:
	var count: int = ENEMIES[enemy_kind]["count"]
	for i in count:
		var kind: StringName = MIXED[i] if enemy_kind == &"mixed" else enemy_kind
		var a := TAU * i / count + randf() * 0.4
		var at := player.global_position + Vector3(cos(a), 0, sin(a)) * (randf_range(20.0, 28.0) if player.tuning.weapon == &"longshot" else randf_range(9.0, 13.0))
		spawn(kind, Vector3(clampf(at.x, -HALF + 3, HALF - 3), 0.1, clampf(at.z, -HALF + 3, HALF - 3)))


func spawn(kind: StringName, at: Vector3) -> ForestCreature:
	var enemy := (load(ENEMIES[kind]["script"]) as GDScript).new() as ForestCreature
	enemy.ground_height = func(_x: float, _z: float) -> float: return 0.0
	level.add_child(enemy)
	enemy.global_position = at + Vector3(0, 4.0 if kind == &"sporebat" else 0.0, 0)
	enemy.set_physics_process(not frozen)
	var style := CombatWeapons.style_for(enemy)
	Effects.burst(self, at + Vector3(0, 0.5, 0), style["color"], 14)
	return enemy


func spawned() -> Array[Node]:
	return level.get_children().filter(func(n: Node) -> bool:
		return n is ForestCreature and not n is TrainingDummy and not (n as ForestCreature).dead)


func clear() -> void:
	for n in level.get_children():
		if n is Pickup or (n is ForestCreature and not n is TrainingDummy):
			n.queue_free()


func set_frozen(on: bool) -> void:
	frozen = on
	for e in spawned():
		e.set_physics_process(not on)
	hud.say("Enemies frozen" if on else "Enemies move")


# --- Poziom ------------------------------------------------------------------------

func _build_level() -> void:
	var ground := load("res://art/materials/ground_meadow.tres") as Material
	_box(Vector3(0, -0.5, 0), Vector3(HALF * 2.0, 1.0, HALF * 2.0), ground)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.45, 0.36, 0.58)
	stone.roughness = 0.9
	for p: Array in PLATFORMS:
		var h: float = p[2]
		_box(Vector3(p[0].x, h * 0.5, p[0].y), Vector3(p[1].x, h, p[1].y), stone)
		var label := Label3D.new()
		label.text = "%.1f m" % h
		label.font_size = 64
		label.pixel_size = 0.006
		label.outline_size = 14
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position = Vector3(p[0].x, h + 0.35, p[0].y)
		add_child(label)
	for s: float in [-1.0, 1.0]:
		_box(Vector3(HALF * s, 1.5, 0), Vector3(1, 3, HALF * 2.0), stone)
		_box(Vector3(0, 1.5, HALF * s), Vector3(HALF * 2.0, 3, 1), stone)


func _box(at: Vector3, size: Vector3, material: Material) -> void:
	var body := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = material
	body.add_child(mesh)
	body.position = at
	add_child(body)

class_name LevelLoader
extends CanvasLayer
## Ekran wczytywania przy zmianie poziomu: pikselowa roślinka (PixelSprout) rośnie na grudce
## wśród gwiazd, póki poziom się wczytuje, a gdy jest gotowy, zakwita i ekran znika.
##   LevelLoader.go("res://scenes/levels/expedition_meadow.tscn", "Wild Meadow")
## Dwie fazy, obie na wątku głównym:
## 1. wczytanie pliku po kawałku: zależności sceny (ResourceLoader.get_dependencies, od liści w górę)
##    jedna po drugiej, a co ~30 ms zwykła klatka; na końcu sama scena wczytuje się już z pamięci.
##    Bez load_threaded_request: wczytanie main.tscn w wątku wywraca Godota 4.7.2 (segfault w teście
##    bez okna, zawieszenie w grze; pętla pustych ścieżek po skompilowaniu main.gd).
## 2. budowa świata (_ready nowej sceny: generatory, rozsiew) blokuje wątek główny, więc ekran
##    podtrzymują wymuszone klatki (RenderingServer.force_draw) przy kolejnych węzłach dodawanych
##    do drzewa (SceneTree.node_added); 3D jest wtedy wyłączone, bo i tak wszystko zasłania ekran.
## Wszystko, co się rusza, to węzły 2D (pozycja, modulate, podmiana treści tekstury),
## bo te zmiany trafiają do serwera rysowania od razu, także w środku _ready.

signal finished

## Kolor jak wygaszenie HUD, żeby wejście było płynne.
const BG := Color(0.05, 0.03, 0.1)
const TITLE_COLOR := Color("e9ddff")
const FADE_IN := 0.25
const FADE_OUT := 0.5
const BLOOM_HOLD := 0.3
## Klatki pod zasłoną po włączeniu 3D (wgranie siatek i potoków na kartę).
const WARMUP_FRAMES := 4
## Odstęp wymuszonych klatek w czasie budowy (pikselowa animacja i tak chodzi ~15 kl./s);
## liczony od końca poprzedniej klatki, więc budowa zawsze dostaje co najmniej tyle czasu.
const PUMP_USEC := 60000
## Ile czasu wczytywania zależności przypada na jedną zwykłą klatkę.
const SLICE_USEC := 30000
## Najwyżej tyle wzrostu przed końcem wczytywania: kwiat otwiera się dopiero przy gotowym poziomie.
const GROWTH_CAP := 0.82
const STAR_COUNT := 48
const MOTE_COUNT := 10
const STAR_COLORS := [Color("d2b4ff"), Color("9ff6ff"), Color("ffc8eb"), Color("ffffff")]

enum Phase { LOADING, BUILDING, WARMUP, BLOOM, FADING }

static var _current: LevelLoader
## Pomiar ostatniej zmiany poziomu (ms): file, build, frames, longest_stall.
static var last_stats := {}

var _path := ""
var _title := ""
var _phase := Phase.LOADING
var _alpha := 0.0
var _time := 0.0
var _growth := 0.0
var _progress := 0.0
var _hold := 0.0
var _warmup := 0
var _key := -1
var _scale := 5
var _base := Vector2.ZERO
var _last_anim := 0
var _last_draw := 0
var _pumps := 0
var _stall := 0
var _sprout := PixelSprout.new()
var _screen: Control
var _plant: Sprite2D
var _glow: Sprite2D
var _plant_tex: ImageTexture
var _glow_tex: ImageTexture
var _stars: Array[Sprite2D] = []
var _star_phase := PackedFloat32Array()
var _motes: Array[Sprite2D] = []


## Zmienia poziom z ekranem wczytywania; `title` = nazwa celu pod roślinką.
## Drugie wywołanie w trakcie wczytywania nic nie robi.
static func go(path: String, title := "") -> void:
	if is_instance_valid(_current):
		return
	var loader := LevelLoader.new()
	loader.name = "LevelLoader"
	loader._path = path
	loader._title = title
	_current = loader
	(Engine.get_main_loop() as SceneTree).root.add_child(loader)


static func active() -> bool:
	return is_instance_valid(_current)


## Czeka, aż ekran wczytywania zniknie (od razu wraca, gdy nic się nie wczytuje).
static func wait() -> void:
	if is_instance_valid(_current):
		await _current.finished


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_step(0.0)
	_run()


func _process(delta: float) -> void:
	_step(minf(delta, 0.05))
	match _phase:
		Phase.WARMUP:
			_warmup += 1
			if _warmup >= WARMUP_FRAMES:
				_phase = Phase.BLOOM
		Phase.BLOOM:
			if _growth >= 1.0:
				_hold += delta
				if _hold >= BLOOM_HOLD:
					_phase = Phase.FADING
		Phase.FADING:
			if _alpha <= 0.0:
				_done()


## Zasłona połyka wejście, żeby stara scena nie otworzyła np. pauzy w trakcie wczytywania.
func _input(_event: InputEvent) -> void:
	if _phase != Phase.FADING:
		get_viewport().set_input_as_handled()


func _run() -> void:
	var tree := get_tree()
	var t0 := Time.get_ticks_msec()
	while _alpha < 1.0:
		await tree.process_frame
	# wczytane zależności trzymamy do końca, żeby nie wypadły z pamięci podręcznej przed samą sceną
	var hold: Array[Resource] = []
	var order := PackedStringArray()
	var visited := {}
	var stack: Array = [[_path, false]]
	var slice := Time.get_ticks_usec()
	while not stack.is_empty():
		var top: Array = stack.pop_back()
		var path: String = top[0]
		if top[1]:
			order.append(path)
		elif not visited.has(path):
			visited[path] = true
			stack.push_back([path, true])
			for dep in ResourceLoader.get_dependencies(path):
				var dep_path := _dependency_path(dep)
				if dep_path != "" and not visited.has(dep_path):
					stack.push_back([dep_path, false])
		if Time.get_ticks_usec() - slice > SLICE_USEC:
			await tree.process_frame
			slice = Time.get_ticks_usec()
	order.remove_at(order.size() - 1)  # sama scena na końcu, już z gotowych części
	for i in order.size():
		if not ResourceLoader.has_cached(order[i]):
			var res := ResourceLoader.load(order[i])
			if res:
				hold.append(res)
		_progress = float(i + 1) / order.size()
		if Time.get_ticks_usec() - slice > SLICE_USEC:
			await tree.process_frame
			slice = Time.get_ticks_usec()
	var packed := load(_path) as PackedScene
	hold.clear()
	var t1 := Time.get_ticks_msec()
	if packed == null:
		push_error("LevelLoader: cannot load %s" % _path)
		_phase = Phase.FADING
		return
	_phase = Phase.BUILDING
	var root := tree.root
	var was_3d_off := root.disable_3d
	root.disable_3d = true
	_last_anim = Time.get_ticks_usec()
	_last_draw = _last_anim
	tree.node_added.connect(_pump)
	tree.node_removed.connect(_pump)
	var err := tree.change_scene_to_packed(packed)
	if err == OK:
		await tree.scene_changed
	tree.node_added.disconnect(_pump)
	tree.node_removed.disconnect(_pump)
	_stall = maxi(_stall, int((Time.get_ticks_usec() - _last_draw) / 1000))
	root.disable_3d = was_3d_off
	if err != OK:
		push_error("LevelLoader: cannot change to %s (%s)" % [_path, error_string(err)])
	last_stats = {"file": t1 - t0, "build": Time.get_ticks_msec() - t1, "frames": _pumps, "longest_stall": _stall}
	print("Loaded %s: file %d ms, build %d ms, %d frames drawn while building, longest stall %d ms" % [_path.get_file(), last_stats.file, last_stats.build, _pumps, _stall])
	_phase = Phase.WARMUP


## Wpis z get_dependencies ("uid::typ::ścieżka" albo starsze "ścieżka::typ") -> ścieżka res://.
func _dependency_path(entry: String) -> String:
	var parts := entry.split("::")
	for part in parts:
		if part.begins_with("res://"):
			return part
	for part in parts:
		if part.begins_with("uid://"):
			var id := ResourceUID.text_to_id(part)
			if ResourceUID.has_id(id):
				return ResourceUID.get_id_path(id)
	return ""


## Wymuszona klatka w czasie budowy poziomu (wątek główny zajęty przez _ready nowej sceny).
func _pump(_node: Node) -> void:
	var now := Time.get_ticks_usec()
	if now - _last_draw < PUMP_USEC:
		return
	_stall = maxi(_stall, int((now - _last_draw) / 1000))
	var dt := minf((now - _last_anim) / 1000000.0, 0.1)
	_last_anim = now
	_step(dt)
	RenderingServer.force_draw(true, dt)
	_pumps += 1
	_last_draw = Time.get_ticks_usec()


func _done() -> void:
	if _current == self:
		_current = null
	finished.emit()
	queue_free()


# --- animacja -------------------------------------------------------------------

func _step(dt: float) -> void:
	_time += dt
	match _phase:
		Phase.LOADING, Phase.BUILDING:
			_alpha = minf(1.0, _alpha + dt / FADE_IN)
			# rośnie z czasem coraz wolniej, a postęp pliku popycha do przodu
			var target := maxf(GROWTH_CAP * (1.0 - exp(-_time / 2.4)), 0.5 * _progress)
			_growth = move_toward(_growth, minf(target, GROWTH_CAP), 0.45 * dt)
		Phase.WARMUP, Phase.BLOOM:
			_alpha = minf(1.0, _alpha + dt / FADE_IN)
			_growth = move_toward(_growth, 1.0, 2.0 * dt)
		Phase.FADING:
			_alpha = maxf(0.0, _alpha - dt / FADE_OUT)
	_screen.modulate.a = _alpha
	_update_plant()
	_animate()


## Nowa klatka roślinki tylko, gdy zmienia się krok wzrostu albo faza kołysania.
func _update_plant() -> void:
	var sway := roundf(sin(_time * 1.4) * 3.0) / 3.0
	var step := floori(_growth * 64.0)
	var key := step * 16 + int(sway * 3.0 + 3.0)
	if key == _key:
		return
	_key = key
	var frame := _sprout.render(step / 64.0, sway)
	if _plant_tex == null:
		_plant_tex = ImageTexture.create_from_image(frame.color)
		_glow_tex = ImageTexture.create_from_image(frame.glow)
		_plant.texture = _plant_tex
		_glow.texture = _glow_tex
	else:
		_plant_tex.update(frame.color)
		_glow_tex.update(frame.glow)


func _animate() -> void:
	var s := float(_scale)
	# grudka unosi się o jeden piksel, poświata pulsuje
	var bob := s * roundf(sin(_time * 1.1) * 0.6)
	_plant.position.y = _base.y + bob
	_glow.position.y = _base.y + bob
	var bloom := clampf((_growth - 0.84) / 0.16, 0.0, 1.0)
	_glow.modulate.a = 0.75 + 0.25 * sin(_time * 2.6) * (1.0 - 0.5 * bloom)
	for i in _stars.size():
		_stars[i].modulate.a = 0.25 + 0.55 * (0.5 + 0.5 * sin(_time * (0.8 + i % 5 * 0.3) + _star_phase[i]))
	# świecące drobinki wznoszą się wokół czubka roślinki
	var top := _base + Vector2(PixelSprout.CX * s, (PixelSprout.SOIL_TOP - PixelSprout.STEM_MAX * minf(_growth * 1.2, 1.0)) * s)
	var speed := 0.12 + 0.1 * bloom
	for i in _motes.size():
		var u := fposmod(float(i) / _motes.size() + _time * speed, 1.0)
		var x := top.x + sin(i * 2.3 + _time * 0.9) * (s * 5.0 + i * s * 1.5)
		var y := top.y + s * 20.0 - u * s * 44.0
		_motes[i].position = (Vector2(x, y) / s).floor() * s
		_motes[i].modulate.a = sin(u * PI) * minf(_growth * 3.0, 1.0) * (0.8 + 0.2 * bloom)


# --- budowa ekranu --------------------------------------------------------------

func _build() -> void:
	var vp := get_viewport().get_visible_rect().size
	_scale = maxi(3, int(vp.y / 170.0))
	var s := float(_scale)
	_screen = Control.new()
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_screen)
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(bg)

	var dot := _pixel_texture(PackedStringArray(["#"]))
	var plus := _pixel_texture(PackedStringArray([".+.", "+#+", ".+."]))
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in STAR_COUNT:
		var star := _sprite(plus if rng.randf() < 0.15 else dot)
		star.position = Vector2(rng.randi_range(0, int(vp.x / s)), rng.randi_range(0, int(vp.y / s))) * s
		star.self_modulate = STAR_COLORS[rng.randi() % STAR_COLORS.size()]
		_screen.add_child(star)
		_stars.append(star)
		_star_phase.append(rng.randf() * TAU)

	var size := Vector2(PixelSprout.W, PixelSprout.H) * s
	_base = (((vp - size) * 0.5 + Vector2(0, -vp.y * 0.05)) / s).floor() * s
	_plant = _sprite(null)
	_plant.position = _base
	_screen.add_child(_plant)
	_glow = _sprite(null)
	_glow.position = _base
	_glow.material = _additive()
	_screen.add_child(_glow)
	for i in MOTE_COUNT:
		var mote := _sprite(dot)
		mote.self_modulate = Color("ffc8eb") if i % 3 == 0 else Color("9ff6ff")
		mote.material = _additive()
		mote.modulate.a = 0.0
		_screen.add_child(mote)
		_motes.append(mote)

	if _title != "":
		var label := Label.new()
		label.text = _title
		label.label_settings = NotebookTheme.world_label_settings(28)
		label.label_settings.font_color = TITLE_COLOR
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.position = Vector2(0, _base.y + size.y + 14)
		label.size = Vector2(vp.x, 40)
		_screen.add_child(label)


func _sprite(texture: Texture2D) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.scale = Vector2(_scale, _scale)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return sprite


func _additive() -> CanvasItemMaterial:
	var material := CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return material


## Mała tekstura z rysunku: '#' pełny piksel, '+' półprzezroczysty, '.' pusty.
func _pixel_texture(rows: PackedStringArray) -> ImageTexture:
	var image := Image.create(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			match rows[y][x]:
				"#":
					image.set_pixel(x, y, Color.WHITE)
				"+":
					image.set_pixel(x, y, Color(1, 1, 1, 0.45))
	return ImageTexture.create_from_image(image)

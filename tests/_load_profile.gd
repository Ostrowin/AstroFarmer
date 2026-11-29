extends Node
## Profil wczytywania poziomu: co zajmuje czas.
##   1. pliki: każda zależność sceny wczytana osobno (od liści w górę, jak LevelLoader), najdłuższe na górze,
##   2. instancjonowanie sceny,
##   3. budowa świata: czas _ready każdego węzła (różnica między kolejnymi sygnałami `ready`, które
##      przychodzą od dzieci do rodzica; węzły tworzone w trakcie liczą się do rodzica, który je tworzy),
##   4. pierwsze klatki (wgranie siatek, kompilacja potoków shaderów).
## Uruchom (z oknem, żeby liczyły się shadery i karta):
##   Godot_v4.7.2-stable_win64_console.exe --path . --windowed --resolution 1600x900 res://tests/_load_profile.tscn -- level=meadow
## level=base|meadow|forest|marsh, top=N (ile pozycji na listach, domyślnie 15),
## from=base: najpierw baza (jak w grze: menu → baza → wyprawa), potem pomiar przejścia na `level`.
## pre=a.gd,b.gd: przed sceną wczytaj i zmierz te pliki po kolei (np. klasy, do których odwołuje się skrypt).
## Przed pomiarem 3 s czekania: zaraz po starcie silnik kompiluje w tle swoje shadery (w grze w czasie menu).

const SCENES := {
	"base": "res://scenes/main.tscn",
	"meadow": "res://scenes/levels/expedition_meadow.tscn",
	"forest": "res://scenes/levels/expedition_mushroom.tscn",
	"marsh": "res://scenes/levels/expedition_marsh.tscn",
}
const BIOMES := {"meadow": &"meadow", "forest": &"mushroom", "marsh": &"marsh"}

var _ready_us := {}
var _paths := {}
var _last := 0
var _enter_end := 0
var _first := true


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var level := "meadow"
	var top := 15
	var from := ""
	var pre := PackedStringArray()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("level="):
			level = arg.get_slice("=", 1)
		elif arg.begins_with("top="):
			top = int(arg.get_slice("=", 1))
		elif arg.begins_with("from="):
			from = arg.get_slice("=", 1)
		elif arg.begins_with("pre="):
			pre = arg.get_slice("=", 1).split(",")
	GameState.save_path = "user://test_load_profile.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path))
	GameState.new_game(2026)
	await get_tree().create_timer(3.0).timeout
	if from != "":
		var prev := (load(SCENES[from]) as PackedScene).instantiate()
		add_child(prev)
		for i in 90:
			await get_tree().process_frame
		prev.queue_free()
		await get_tree().process_frame
		print("(najpierw %s, potem pomiar)" % from)
	if BIOMES.has(level):
		GameState.start_run({}, {"biome": BIOMES[level]})
	var path: String = SCENES[level]
	var t_all := Time.get_ticks_usec()
	for f in pre:
		var tp := Time.get_ticks_usec()
		load(f if f.begins_with("res://") else "res://" + f)
		print("   pre %7.1f ms  %s" % [(Time.get_ticks_usec() - tp) / 1000.0, f])
	# 1. pliki
	var deps: Array[String] = []
	_collect(path, deps, {})
	var dep_times: Array = []
	for d in deps:
		var t := Time.get_ticks_usec()
		ResourceLoader.load(d)
		dep_times.append([Time.get_ticks_usec() - t, d, dep_times.size() + 1])
	var t_scene := Time.get_ticks_usec()
	var ps := ResourceLoader.load(path) as PackedScene
	var scene_file := Time.get_ticks_usec() - t_scene
	var files := Time.get_ticks_usec() - t_all
	# 2. instancjonowanie
	var t_inst := Time.get_ticks_usec()
	var root := ps.instantiate()
	var inst := Time.get_ticks_usec() - t_inst
	if "return_scene" in root:
		root.set("return_scene", "")
	var nodes: Array[Node] = [root]
	nodes.append_array(root.find_children("*", "", true, false))
	for n in nodes:
		_paths[n] = _name_path(n, root)
		n.ready.connect(_on_ready.bind(n))
		n.tree_entered.connect(func() -> void: _enter_end = Time.get_ticks_usec())
	# 3. budowa
	var t_build := Time.get_ticks_usec()
	_last = t_build
	add_child(root)
	var build := Time.get_ticks_usec() - t_build
	if root.get("director"):
		(root.get("director") as Object).set("enabled", false)
	# 4. pierwsze klatki
	var frames := PackedFloat32Array()
	var tf := Time.get_ticks_usec()
	for i in 12:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		frames.append((now - tf) / 1000.0)
		tf = now
	var total := Time.get_ticks_usec() - t_all
	# wynik
	print("\n=== %s: razem %.0f ms (pliki %.0f, instancja %.0f, budowa %.0f, 12 klatek %.0f) ===" % [
		level, total / 1000.0, files / 1000.0, inst / 1000.0, build / 1000.0, _sum(frames)])
	dep_times.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("-- pliki: %d zależności, %.0f ms; sam plik sceny %.0f ms" % [deps.size(), files / 1000.0, scene_file / 1000.0])
	for i in mini(top, dep_times.size()):
		print("   %7.1f ms  #%d %s" % [dep_times[i][0] / 1000.0, dep_times[i][2], dep_times[i][1]])
	var rows: Array = []
	for k: Variant in _ready_us:
		rows.append([_ready_us[k], k])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("-- budowa (_ready, z węzłami tworzonymi w trakcie): %.0f ms" % (build / 1000.0))
	for i in mini(top, rows.size()):
		print("   %7.1f ms  %s" % [rows[i][0] / 1000.0, rows[i][1]])
	var fr := ""
	for f in frames:
		fr += "%.0f " % f
	print("-- klatki po dodaniu (ms): %s" % fr)
	get_tree().quit()


func _on_ready(n: Node) -> void:
	var now := Time.get_ticks_usec()
	var key: String = _paths.get(n, str(n))
	if _first:
		# przed pierwszym _ready wszystkie węzły wchodzą do drzewa (_enter_tree, od góry)
		_first = false
		_ready_us["(wejście do drzewa)"] = _enter_end - _last
		_last = _enter_end
	_ready_us[key] = int(_ready_us.get(key, 0)) + now - _last
	_last = now


## Zależności od liści w górę (każda raz), ścieżki res://.
func _collect(path: String, out: Array[String], seen: Dictionary) -> void:
	for dep in ResourceLoader.get_dependencies(path):
		var p := dep.get_slice("::", dep.get_slice_count("::") - 1)
		if p.begins_with("uid://"):
			p = ResourceUID.get_id_path(ResourceUID.text_to_id(p))
		if p == "" or seen.has(p):
			continue
		seen[p] = true
		_collect(p, out, seen)
		out.append(p)


func _name_path(n: Node, root: Node) -> String:
	var parts: Array[String] = []
	var cur := n
	while cur and cur != root:
		parts.push_front(String(cur.name))
		cur = cur.get_parent()
	return "/".join(parts) if not parts.is_empty() else String(root.name) + " (korzeń)"


func _sum(a: PackedFloat32Array) -> float:
	var s := 0.0
	for x in a:
		s += x
	return s

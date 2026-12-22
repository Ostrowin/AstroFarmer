extends Node
## Wspólny styl modeli. Dwa profile:
##   stary: cel-shading (ostre tony światła, jasna krawędź) i drobne plamy farby,
##   nowy (film): miękkie światło i duże plamy farby, w krainach z nowym wyglądem (LandLook, docs/Wspolny_wyglad_plan.md).
## Działa na zwykłe StandardMaterial3D, więc świecenie roślin, mutacje i obwódki działają jak wcześniej.
## Każdy MeshInstance3D wchodzący do drzewa sceny dostaje styl automatycznie. Materiały są współdzielone między
## krainami, dlatego zmiana profilu przestawia wszystkie zapamiętane.
## W nowym profilu shader krainy x.gdshader zamienia się na x_look.gdshader, jeśli taki plik jest (także w MultiMesh).

## Kolory farmera w nowym wyglądzie (według kadrów wzorcowych): słomkowy kapelusz i brązowy plecak zamiast kremu
## i oliwki. Mnożą kolor z wierzchołków, więc przetarcia i brud zostają.
const FILM_ALBEDO := {"PL2_Straw": Color(1.0, 0.76, 0.2), "PL2_Hard": Color(1.45, 0.7, 0.34)}
const TWIN_SUFFIX := "_look.gdshader"

## Wyłącznik (np. do porównań w testach).
var enabled := true
## Nowy profil. Ustawia set_film().
var film := false
## Dodatkowe pary stary shader -> nowy (próby w testach, zanim powstanie plik "_look").
var twins := {}

var _paint: NoiseTexture2D
var _paint_film: ImageTexture
var _paint_soft: ImageTexture
var _done: Dictionary = {}
var _albedo := {}  # materiał -> kolor sprzed FILM_ALBEDO
var _swapped := {}  # ShaderMaterial -> stary shader
var _queue: Array[GeometryInstance3D] = []


func _ready() -> void:
	_paint = _make_paint()
	get_tree().node_added.connect(_on_node_added)


func _on_node_added(node: Node) -> void:
	if enabled and node is MeshInstance3D:
		apply(node as MeshInstance3D)
	if film and node is GeometryInstance3D:
		_enqueue(node as GeometryInstance3D)


## Nakłada styl na wszystkie materiały siatki (materiały są współdzielone, więc raz na materiał).
func apply(mi: MeshInstance3D) -> void:
	if mi.mesh == null:
		return
	_style(mi.material_override)
	for i in mi.mesh.get_surface_count():
		_style(mi.get_surface_override_material(i))
		_style(mi.mesh.surface_get_material(i))


## Włącza nowy profil dla poziomu `root` albo wraca do starego.
func set_film(on: bool, root: Node = null) -> void:
	if on != film:
		film = on
		for m: BaseMaterial3D in _done:
			_set_style(m)
	if on:
		if root:
			for node in root.find_children("*", "GeometryInstance3D", true, false):
				_enqueue(node as GeometryInstance3D)
	else:
		_queue.clear()
		for m: ShaderMaterial in _swapped:
			m.shader = _swapped[m]
		_swapped.clear()


## Shader sprzed podmiany (porównania typu "czy to materiał bagna").
func base_shader(m: ShaderMaterial) -> Shader:
	return _swapped.get(m, m.shader)


# --- Zwykłe materiały ---------------------------------------------------------------

func _style(material: Material) -> void:
	var m := material as BaseMaterial3D
	if m == null or _done.has(m):
		return
	# Nieoświetlone (cząsteczki, napisy) i przezroczyste (szkło, mgła) zostają gładkie.
	if m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return
	_done[m] = true
	_set_style(m)


func _set_style(m: BaseMaterial3D) -> void:
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT if film else BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX if film else BaseMaterial3D.SPECULAR_TOON
	if FILM_ALBEDO.has(m.resource_name):
		if film and not _albedo.has(m):
			_albedo[m] = m.albedo_color
			m.albedo_color = FILM_ALBEDO[m.resource_name]
		elif not film and _albedo.has(m):
			m.albedo_color = _albedo[m]
			_albedo.erase(m)
	m.rim_enabled = true
	m.rim = 0.25 if film else 0.5
	m.rim_tint = 0.6 if film else 0.3
	m.detail_enabled = true
	m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
	# Triplanar w przestrzeni obiektu: plamy nie "pływają" po animowanych modelach.
	m.uv2_triplanar = true
	m.uv2_world_triplanar = false
	if film:
		if _paint_film == null:
			_paint_film = _make_film(1.0)
			_paint_soft = _make_film(0.35)
		# Modele z własną malowaną teksturą dostają tylko lekkie plamy.
		m.detail_albedo = _paint_soft if m.albedo_texture else _paint_film
		m.uv2_scale = Vector3(0.3, 0.3, 0.3)
	else:
		m.detail_albedo = _paint
		m.uv2_scale = Vector3(0.45, 0.45, 0.45)


# --- Shadery krain ------------------------------------------------------------------

## Podmiana na końcu klatki: skrypty krain zdążą nadać materiały i przemalować je po starym shaderze.
func _enqueue(node: GeometryInstance3D) -> void:
	if _queue.is_empty():
		_flush.call_deferred()
	_queue.append(node)


func _flush() -> void:
	var nodes := _queue
	_queue = []
	if not film:
		return
	for node in nodes:
		if not is_instance_valid(node):
			continue
		_swap(node.material_override)
		var mesh: Mesh = null
		if node is MeshInstance3D:
			mesh = (node as MeshInstance3D).mesh
			for i in (node as MeshInstance3D).get_surface_override_material_count():
				_swap((node as MeshInstance3D).get_surface_override_material(i))
		elif node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh:
			mesh = (node as MultiMeshInstance3D).multimesh.mesh
		if mesh:
			for i in mesh.get_surface_count():
				_swap(mesh.surface_get_material(i))


func _swap(material: Material) -> void:
	var m := material as ShaderMaterial
	if m == null or m.shader == null or _swapped.has(m):
		return
	var old := m.shader
	if not twins.has(old):
		var path := old.resource_path.trim_suffix(".gdshader") + TWIN_SUFFIX
		twins[old] = load(path) if old.resource_path.ends_with(".gdshader") and not old.resource_path.ends_with(TWIN_SUFFIX) \
			and ResourceLoader.exists(path) else null
	if twins[old] != null:
		_swapped[m] = old
		m.shader = twins[old]


# --- Tekstury farby -----------------------------------------------------------------

## Stare plamy: komórki z poszarpanymi brzegami, jasność 0.86-1.06.
static func _make_paint() -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_CELLULAR
	noise.frequency = 0.02
	noise.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
	noise.domain_warp_enabled = true
	noise.domain_warp_amplitude = 30.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.86, 0.86, 0.86))
	ramp.set_color(1, Color(1.06, 1.06, 1.06))
	var tex := NoiseTexture2D.new()
	tex.noise = noise
	tex.seamless = true
	tex.width = 256
	tex.height = 256
	tex.color_ramp = ramp
	return tex


## Nowe plamy z tego samego szumu co look.gdshaderinc: chłodne ciemne i ciepłe jasne miejsca.
static func _make_film(strength: float) -> ImageTexture:
	var src := LandLook.paint_image()
	var img := Image.create(src.get_width(), src.get_height(), false, Image.FORMAT_RGB8)
	for y in img.get_height():
		for x in img.get_width():
			var c := src.get_pixel(x, y)
			var k := clampf((c.r - 0.5) * 1.9 + (c.g - 0.5) * 0.8 + 0.5, 0.0, 1.0)
			var tone := Color(0.56, 0.6, 0.7).lerp(Color(1.0, 0.99, 0.95), k) * (0.88 + 0.12 * c.b)
			img.set_pixel(x, y, Color.WHITE.lerp(tone, strength))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

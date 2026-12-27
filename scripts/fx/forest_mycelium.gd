extends RefCounted
## Przełącznik tańszej grzybni lasu (mycelium_baked.gdshaderinc). Domyślnie wyłączona: las wygląda jak dotąd.
## Do porównania i pomiaru: argument "-- mycelium=baked" (wersja debug). Włączy ją dopiero nowy wygląd lasu.

const EXACT := "res://art/materials/mycelium.gdshaderinc"
const BAKED := "res://art/materials/mycelium_baked.gdshaderinc"
const TEXTURE := "res://art/materials/mycelium_threads.res"

## Shader z tą grzybnią, raz na każdy shader źródłowy.
static var _shaders := {}


static func enabled() -> bool:
	return OS.is_debug_build() and OS.get_cmdline_user_args().has("mycelium=baked")


## Wołane po nadaniu materiałowi shadera ziemi albo ściany jaskini.
static func apply(m: ShaderMaterial, on := enabled()) -> void:
	if not on:
		return
	m.shader = baked_shader(m.shader)
	m.set_shader_parameter("mycelium_tex", load(TEXTURE))


static func baked_shader(source: Shader) -> Shader:
	if not _shaders.has(source.resource_path):
		var shader := Shader.new()
		shader.code = source.code.replace(EXACT, BAKED)
		_shaders[source.resource_path] = shader
	return _shaders[source.resource_path]

extends RefCounted
## Tańsza grzybnia lasu (mycelium_baked.gdshaderinc), włączona decyzją autora z 2026-12-27: 4-7 ms mniej na karcie.
## Dawną, liczoną w całości w shaderze, pokazuje do porównania argument "-- mycelium=exact" (wersja debug).

const EXACT := "res://art/materials/mycelium.gdshaderinc"
const BAKED := "res://art/materials/mycelium_baked.gdshaderinc"
const TEXTURE := "res://art/materials/mycelium_threads.res"

## Shader z tą grzybnią, raz na każdy shader źródłowy.
static var _shaders := {}


static func enabled() -> bool:
	return not (OS.is_debug_build() and OS.get_cmdline_user_args().has("mycelium=exact"))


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

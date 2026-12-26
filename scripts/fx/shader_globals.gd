class_name ShaderGlobals
extends RefCounted
## Parametry wspólne dla wszystkich shaderów naraz (`global uniform`, zadeklarowane w
## art/materials/common.gdshaderinc, wartości startowe w Ustawieniach projektu → Shader Globals).
## Jedno wywołanie zamiast ustawiania tego samego parametru w każdym materiale osobno.
## Ostatnie wartości są też tutaj (odczyt z RenderingServer jest wolny i w trybie headless nie działa).

## 0 = dzień, 1 = noc. Ustawia DayNight.apply co klatkę.
static var night := 0.0
## Kierunek wiatru na płaszczyźnie XZ (długość 1). Ustawia teren Szczytów przy generowaniu.
static var wind_dir := Vector2.RIGHT
## Mnożnik ruchu roślin od wiatru: 1 = zwykły, 0 = bezruch (np. laboratorium drzew).
static var wind_strength := 1.0


static func set_night(value: float) -> void:
	night = value
	RenderingServer.global_shader_parameter_set(&"night", value)


static func set_wind_dir(value: Vector2) -> void:
	wind_dir = value.normalized() if value.length_squared() > 0.0 else Vector2.RIGHT
	RenderingServer.global_shader_parameter_set(&"wind_dir", wind_dir)


static func set_wind_strength(value: float) -> void:
	wind_strength = value
	RenderingServer.global_shader_parameter_set(&"wind_strength", value)


## Stopy gracza (odginanie roślin w shaderach: player_push w common.gdshaderinc). Ustawia TrailMap co klatkę.
static func set_player_pos(value: Vector3) -> void:
	RenderingServer.global_shader_parameter_set(&"player_pos", value)


## Światło i kolor krainy z nowym wyglądem (look.gdshaderinc). Kolory liniowe, już z energią. Ustawia LandLook.
static func set_look(up: Color, down: Color, rim: Color, tint: Color, tint_strength: float, dir: Vector3) -> void:
	RenderingServer.global_shader_parameter_set(&"look_up", Vector3(up.r, up.g, up.b))
	RenderingServer.global_shader_parameter_set(&"look_down", Vector3(down.r, down.g, down.b))
	RenderingServer.global_shader_parameter_set(&"look_rim", Vector3(rim.r, rim.g, rim.b))
	RenderingServer.global_shader_parameter_set(&"look_tint", Vector4(tint.r, tint.g, tint.b, tint_strength))
	RenderingServer.global_shader_parameter_set(&"look_dir", dir)


static func set_look_paint(texture: Texture2D) -> void:
	RenderingServer.global_shader_parameter_set(&"look_paint_tex", texture)


## Nocna fala od kroków (NightWave): kolor liniowy i siła 0..1; cztery pierścienie (x, z, promień, siła) w kolumnach.
static func set_wave_color(color: Color, amount: float) -> void:
	RenderingServer.global_shader_parameter_set(&"wave_color", Vector4(color.r, color.g, color.b, amount))


static func set_wave_rings(rings: Projection) -> void:
	RenderingServer.global_shader_parameter_set(&"wave_rings", rings)


## Mapa śladów: tekstura (R = świeżość) i obszar świata (x0, z0, bok). Bez mapy (rect.z = 0) shadery jej nie czytają.
static func set_trail(texture: Texture2D, rect: Vector4) -> void:
	if texture:
		RenderingServer.global_shader_parameter_set(&"trail_tex", texture)
	RenderingServer.global_shader_parameter_set(&"trail_rect", rect)

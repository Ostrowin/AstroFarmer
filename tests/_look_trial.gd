class_name LookTrial
extends RefCounted
## Próba wspólnego malowania (look.gdshaderinc), zanim agenci krain napiszą pliki "_look": dokleja je w pamięci
## do dzisiejszych shaderów. Używa jej tylko tests/_look_bench.gd z argumentem "trial". Nie jest częścią gry.

## Shader -> [plama, siła, kolor krainy, krawędź, prześwit]
const PAINT := {
	"marsh_prop": [4.0, 1.0, 1.0, 0.8, 0.5],
	"marsh_floor": [4.5, 1.0, 1.0, 0.0, 0.0],
	"marsh_mud": [6.0, 0.9, 1.0, 0.0, 0.0],
	"ground": [5.0, 0.8, 1.0, 0.0, 0.0],
	"flora_leaf": [2.0, 0.7, 1.0, 0.5, 0.8],
	"flora_bark": [3.0, 1.0, 1.0, 0.7, 0.0],
	"flora_mush": [3.0, 0.9, 1.0, 0.7, 0.3],
	"flora_rock": [5.0, 1.0, 1.0, 0.6, 0.0],
}
## Farma w południe według FA z main4.gd.
const FARM := {
	"top": Color("4a86dc"), "mid": Color("a9c4f4"), "glow": Color("ffe2c0"), "disc": Color("fffaf0"), "haze": Color("bcd4ea"),
	"up": Color("9cc0dc"), "dn": Color("4a5078"), "sun": Color("fff0cc"), "tint": Color("a8e8d8"), "dark": Color("4a5078"),
	"accent": Color("ff6aa8"), "ramp": [],
}
const FARM_TUNE := {
	"disc_height": 27.0, "light_height": 0.66, "sun_energy": [1.3, 0.4], "ambient": [0.7, 0.5], "fog": [24.0, 262.0, 65.0, 0.6, 1.0],
	"fog_scatter": 0.04, "mountain_fog": 0.0028, "saturation": 1.18, "contrast": 1.1, "tint": 0.05, "disc_radius": 4.0, "sheen": 7.0,
	"threshold": 1.0, "glow": [0.8, 1.0], "night_glow": 0.0, "clear_disc": false,
}


static func prepare(land: String, level: Node, dn: DayNight, env: Environment, sun: DirectionalLight3D) -> void:
	for key: String in PAINT:
		var old: Shader = load("res://art/materials/%s.gdshader" % key)
		Stylize.twins[old] = twin(old, PAINT[key])
	if land == "farm":
		dn.look = LandLook.new()
		dn.look.overrides = FARM_TUNE
		dn.look.setup(&"marsh", dn, env, sun, Vector2(-0.62, -0.72), level.find_child("Mountains", true, false) as MountainRange)
		dn.look.set_palette(&"farm", FARM)


static func twin(old: Shader, p: Array) -> Shader:
	var code := old.code.replace("diffuse_toon, ", "").replace(", specular_disabled", "")
	if code.contains("render_mode "):
		code = code.replace("render_mode ", "render_mode ambient_light_disabled, specular_disabled, ")
	else:
		code = code.replace("shader_type spatial;", "shader_type spatial;\nrender_mode ambient_light_disabled, specular_disabled;")
	# Stary drobny wzór ziemi (grudki z bliska) i szum rozmywany pod ostrym kątem dawały smugi zamiast plam.
	code = code.replace("if (near > 0.0) {", "if (false) {")
	code = code.replace("noise_tex : repeat_enable, filter_linear_mipmap;", "noise_tex : repeat_enable, filter_linear_mipmap_anisotropic;")
	code = code.replace("col *= 0.85 + 0.25 * n(p, 4.0);", "")
	var common := "#include \"res://art/materials/common.gdshaderinc\"\n"
	var at := code.find(";", code.find("render_mode ")) + 1
	code = code.insert(at, "\n#include \"res://art/materials/look.gdshaderinc\"\n")
	if not code.contains(common.strip_edges()):
		code = code.insert(at, "\n" + common)
	var end := code.rfind("}")
	var lite := "_LITE" if old.resource_path.contains("floor") or old.resource_path.contains("ground") else ""
	return _make(code.substr(0, end) + "\tLOOK_FRAGMENT" + lite + "(%.2f, %.2f, %.2f, %.2f)\n}\nvoid light() {\n\tLOOK_LIGHT(%.2f)\n}\n" % p)


static func _make(code: String) -> Shader:
	var s := Shader.new()
	s.code = code
	return s


## Jaśniejsze kolory, które docelowo ustawi agent krainy (bagno: paleta MA z main4.gd).
static func recolor(land: String, level: Node) -> void:
	if land == "farm":
		for m: ShaderMaterial in Stylize._swapped:
			if (Stylize._swapped[m] as Shader).resource_path.ends_with("/ground.gdshader"):
				for pair: Array in [["c_light", "4ecaa8"], ["c_dark", "1f8a86"], ["c_third", "3cae9a"]]:
					m.set_shader_parameter(pair[0], Color(pair[1]))
		return
	var floor_mat := (level.get_node("Level/Terrain") as MarshTerrain).floor_material
	for pair: Array in [["c_mud", "22402c"], ["c_wet", "2a4c34"], ["c_moss", "3a6a34"], ["c_sedge", "5c8a3c"], ["c_earth", "34523a"],
			["c_dry", "6a8f40"], ["c_heather", "4a5c40"], ["c_sphagnum", "6a5a4a"]]:
		floor_mat.set_shader_parameter(pair[0], Color(pair[1]))
	for m: ShaderMaterial in Stylize._swapped:
		if (Stylize._swapped[m] as Shader).resource_path.ends_with("marsh_prop.gdshader") and m.get_shader_parameter("albedo") is Color:
			m.set_shader_parameter("albedo", (m.get_shader_parameter("albedo") as Color) * 1.35)
	# farmer i stwory: krawędź słabsza niż dziś
	var mood := level.get("mood") as MarshMood
	mood.get("_rim").set_shader_parameter("color", Color("a8d452") * 0.12)
	mood.get("_enemy_rim").set_shader_parameter("color", Color("d4eab0") * 0.9)

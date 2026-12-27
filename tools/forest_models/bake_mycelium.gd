extends SceneTree
## Zapisuje wzór grzybni do art/materials/mycelium_threads.res (bez karty graficznej, kilkanaście sekund):
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/forest_models/bake_mycelium.gd
## Ten sam zawirowany szum co myc_layer() w mycelium.gdshaderinc, ale powtarzalny co PERIOD komórek.

const OUT := "res://art/materials/mycelium_threads.res"
const SIZE := 768
const PERIOD := 12       # jak MYC_PERIOD w mycelium_baked.gdshaderinc
const WARP_PERIOD := 4   # zawirowanie ma 1/3 częstości (w shaderze 0,35)


func _initialize() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7421
	var base := _lattice(rng, PERIOD)
	var warp_x := _lattice(rng, WARP_PERIOD)
	var warp_y := _lattice(rng, WARP_PERIOD)
	var step := float(PERIOD) / SIZE
	var value := PackedFloat32Array()
	value.resize(SIZE * SIZE)
	for y in SIZE:
		for x in SIZE:
			var q := Vector2(x + 0.5, y + 0.5) * step
			var w := q * (float(WARP_PERIOD) / PERIOD)
			q += Vector2(_noise(warp_x, WARP_PERIOD, w), _noise(warp_y, WARP_PERIOD, w)) * 0.9
			value[y * SIZE + x] = _noise(base, PERIOD, q)
	var data := PackedFloat32Array()
	data.resize(SIZE * SIZE * 4)
	for y in SIZE:
		for x in SIZE:
			var i := (y * SIZE + x) * 4
			data[i] = value[y * SIZE + x]
			data[i + 1] = (value[y * SIZE + (x + 1) % SIZE] - value[y * SIZE + (x + SIZE - 1) % SIZE]) / (2.0 * step)
			data[i + 2] = (value[(y + 1) % SIZE * SIZE + x] - value[(y + SIZE - 1) % SIZE * SIZE + x]) / (2.0 * step)
			data[i + 3] = 1.0
	var image := Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGBAF, data.to_byte_array())
	image.convert(Image.FORMAT_RGBAH)
	image.generate_mipmaps()
	var error := ResourceSaver.save(ImageTexture.create_from_image(image), OUT, ResourceSaver.FLAG_COMPRESS)
	print("%s: %s" % [OUT, error_string(error)])
	quit(0 if error == OK else 1)


func _lattice(rng: RandomNumberGenerator, period: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in period * period:
		out.append(Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)))
	return out


## myc_noise() z shadera, z kierunkami z tablicy zamiast z sin().
func _noise(lattice: PackedVector2Array, period: int, p: Vector2) -> float:
	var x := floori(p.x)
	var y := floori(p.y)
	var f := Vector2(p.x - x, p.y - y)
	var u := f * f * f * (f * (f * 6.0 - Vector2(15.0, 15.0)) + Vector2(10.0, 10.0))
	var x0 := posmod(x, period)
	var x1 := posmod(x + 1, period)
	var y0 := posmod(y, period) * period
	var y1 := posmod(y + 1, period) * period
	var a := lattice[y0 + x0].dot(f)
	var b := lattice[y0 + x1].dot(f - Vector2(1, 0))
	var c := lattice[y1 + x0].dot(f - Vector2(0, 1))
	var d := lattice[y1 + x1].dot(f - Vector2(1, 1))
	return lerpf(lerpf(a, b, u.x), lerpf(c, d, u.x), u.y) * 1.6

extends SceneTree
## Zapisuje nitki grzybni wychodzące z jednego serca do art/materials/mycelium_heart.res (bez karty, kilkanaście sekund):
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/forest_models/bake_heart.gd
## Koło o promieniu 1 na środku tekstury. R = wartość (nitka tam, gdzie 0), GB = nachylenie na jednostkę promienia,
## A = siła (każda nitka kończy się gdzie indziej). Nitki idą od środka i rozwidlają się, nie zamykają się w pętle.

const OUT := "res://art/materials/mycelium_heart.res"
const SIZE := 768
const FIRST := 7                         # pierwszych nitek jest 2 x tyle
const FORKS := [0.26, 0.66]              # promienie, przy których z każdej nitki wyrastają dwie boczne


func _initialize() -> void:
	var wide := _noise(31, 1.1)
	var fine := _noise(32, 3.2)
	var ends := _noise(33, 1.6)
	var value := PackedFloat32Array()
	var power := PackedFloat32Array()
	value.resize(SIZE * SIZE)
	power.resize(SIZE * SIZE)
	for y in SIZE:
		for x in SIZE:
			var q := Vector2(x + 0.5, y + 0.5) / SIZE * 2.0 - Vector2.ONE
			var r := maxf(q.length(), 0.002)
			# Kręcą się coraz mocniej z odległością; wszystkie w podobną stronę, więc się nie krzyżują.
			var a := q.angle() + (wide.get_noise_2d(q.x, q.y) * 0.75 + fine.get_noise_2d(q.x, q.y) * 0.13) * smoothstep(0.03, 0.8, r)
			# s * (s^2 - c) ma jedno zero przy c < 0 i trzy przy c > 0, więc boczne nitki wyrastają z głównej. Przy c = 0,75
			# to dokładnie sin(3x), czyli gotowy początek następnego rozwidlenia. Miejsce rozwidlenia każda nitka ma trochę inne.
			# Różne odstępy: w jednych stronach nitki idą gęściej, w innych rzadziej.
			a += 0.2 * sin(a * 2.0 + 0.7) + 0.09 * sin(a * 3.0 + 2.1)
			var v := sin(FIRST * a)
			var turn := Vector2.from_angle(a) * 2.3
			var flip := 1.0
			for i in FORKS.size():
				var at: float = FORKS[i] + 0.09 * ends.get_noise_2d(turn.x + i * 7.0, turn.y)
				# Kwadrat po rozwidleniu: boczne nitki odchodzą pod małym kątem, bez grotów strzałek.
				var past := (r - at) / 0.3
				var c := maxf(past * 1.5, -0.6) if past < 0.0 else minf(0.75 * past * past, 0.75)
				# Dzielnik i znak pilnują, żeby na granicy dwóch rozwidleń wartość nie skakała (skok rysowałby fałszywą nitkę).
				v = v * (v * v - c) / lerpf(v * v + 0.6, 1.0, (c + 0.6) / 1.35)
				if c < 0.75:
					break
				v *= -4.0
				flip = -flip
			v *= flip
			value[y * SIZE + x] = v
			var dir := Vector2.from_angle(a) * 1.7
			var end := 0.78 + 0.34 * ends.get_noise_2d(dir.x, dir.y) + 0.12 * fine.get_noise_2d(dir.x * 3.0, dir.y * 3.0)
			power[y * SIZE + x] = 1.0 - smoothstep(end - 0.25, minf(end, 0.98), r)
	var step := 2.0 / SIZE
	var data := PackedFloat32Array()
	data.resize(SIZE * SIZE * 4)
	for y in SIZE:
		for x in SIZE:
			var i := (y * SIZE + x) * 4
			data[i] = value[y * SIZE + x]
			data[i + 1] = (value[y * SIZE + mini(x + 1, SIZE - 1)] - value[y * SIZE + maxi(x - 1, 0)]) / (2.0 * step)
			data[i + 2] = (value[mini(y + 1, SIZE - 1) * SIZE + x] - value[maxi(y - 1, 0) * SIZE + x]) / (2.0 * step)
			data[i + 3] = power[y * SIZE + x]
	var image := Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGBAF, data.to_byte_array())
	image.convert(Image.FORMAT_RGBAH)
	image.generate_mipmaps()
	var error := ResourceSaver.save(ImageTexture.create_from_image(image), OUT, ResourceSaver.FLAG_COMPRESS)
	print("%s: %s" % [OUT, error_string(error)])
	quit(0 if error == OK else 1)


func _noise(noise_seed: int, frequency: float) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = noise_seed
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = frequency
	n.fractal_octaves = 2
	return n

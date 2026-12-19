class_name NoiseLattice
extends RefCounted
## Tekstura 3D z losowymi wartościami dla lattice3() (art/materials/noise_lattice.gdshaderinc). Jedna na całą grę (256 kB).

const SIZE := 64

static var _tex: ImageTexture3D


static func texture() -> ImageTexture3D:
	if _tex == null:
		var rng := RandomNumberGenerator.new()
		rng.seed = 64
		var slices: Array[Image] = []
		for z in SIZE:
			var data := PackedByteArray()
			data.resize(SIZE * SIZE)
			for i in range(0, data.size(), 4):
				data.encode_u32(i, rng.randi())
			slices.append(Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_R8, data))
		_tex = ImageTexture3D.new()
		_tex.create(Image.FORMAT_R8, SIZE, SIZE, SIZE, false, slices)
	return _tex

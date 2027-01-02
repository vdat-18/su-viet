extends RefCounted
## The one picture all shaders of the 3D view share: how a brush full of thick colour goes over paper. Made in code, always
## the same, its edges meet (it repeats).
##   R  broad washes, about six to the side      G  dry strokes of a wide brush, along x
##   B  the grain of the paper                   A  dabs, about twenty-four to the side

const SIDE := 256
static var _tex: ImageTexture


static func sheet() -> ImageTexture:
	if _tex != null:
		return _tex
	var layers: Array[PackedByteArray] = [_noise(11, SIDE, SIDE, 0.022, 3), _noise(23, 32, SIDE, 0.15, 2), _noise(37, SIDE, SIDE, 0.42, 1), _noise(53, SIDE, SIDE, 0.095, 2)]
	var out := PackedByteArray()
	out.resize(SIDE * SIDE * 4)
	for c in 4:
		var from := layers[c]
		var j := c
		for i in SIDE * SIDE:
			out[j] = from[i]
			j += 4
	var im := Image.create_from_data(SIDE, SIDE, false, Image.FORMAT_RGBA8, out)
	im.generate_mipmaps()
	_tex = ImageTexture.create_from_image(im)
	return _tex


## The colours of a scene as a gouache painter would mix them: everything gets a little of the same ochre, so that the ground
## stays calm under the people; the lower wash leans to the cool side of the same green.
static func mixed(key: String, c: Color) -> Color:
	match key:
		"grass": return c.lerp(Color("b2bd8a"), 0.30)
		"grass2": return c.lerp(Color("6f9678"), 0.36)
		"earth": return c.lerp(Color("c79a68"), 0.25)
		"road": return c.lerp(Color("ecd6a4"), 0.28)
	return c


static func _noise(seed_: int, w: int, h: int, often: float, octaves: int) -> PackedByteArray:
	var n := FastNoiseLite.new()
	n.seed = seed_
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = often
	n.fractal_type = FastNoiseLite.FRACTAL_FBM if octaves > 1 else FastNoiseLite.FRACTAL_NONE
	n.fractal_octaves = octaves
	var im := n.get_seamless_image(w, h)
	im.convert(Image.FORMAT_L8)
	if w != SIDE or h != SIDE:
		im.resize(SIDE, SIDE, Image.INTERPOLATE_CUBIC)
	return im.get_data()

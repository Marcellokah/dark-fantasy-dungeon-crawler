class_name SurfacePainter
extends RefCounted
## Paints the old, dirty pixel textures of a zone from its colors. Equal looks give equal pictures.

const DENSITY: float = 16.0

var _look: ZoneLook
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(look: ZoneLook) -> void:
	_look = look
	_rng.seed = look.texture_seed


## Moves the random numbers on, as if something had been painted.
func skip(draws: int) -> void:
	for i: int in draws:
		_rng.randi()


## Irregular stone blocks with chipped edges, blotches, cracks, drips and growth.
## A larger picture repeats less often on big things. Its size is in texels.
func masonry(stone: PackedColorArray, rows: Vector2i, widths: Vector2i, cracks: int, drips: int, size: int = 128) -> ImageTexture:
	var image: Image = Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	image.fill(_look.mortar)
	var clouds: Image = _noise(size, 0.05)
	var y: int = 0
	while y < size:
		var height: int = _part(rows, size - y)
		var x: int = 0
		var shift: int = _rng.randi_range(0, widths.y)
		while x < size:
			var width: int = _part(widths, size - x)
			_block(image, clouds, stone, Rect2i(x + shift, y, width, height))
			x += width
		y += height
	for i: int in roundi(drips * _look.wear):
		_drip(image)
	for i: int in roundi(cracks * _look.wear):
		_crack(image, stone[0])
	_grow(image, size)
	return _finish(image)


## Worn carved band, one meter high.
func carved_band() -> ImageTexture:
	var image: Image = Image.create_empty(64, 16, false, Image.FORMAT_RGBA8)
	var trim: PackedColorArray = _look.trim
	var wear: Image = _noise(64, 0.09)
	for y: int in 16:
		for x: int in 64:
			var tone: int = 1
			if y == 0 or y == 13:
				tone = 0
			elif y == 2 or y == 12 or y == 15:
				tone = 3
			elif y >= 3 and y <= 10:
				tone = 0 if _look.carving[y - 3][x % 8] == "#" else 3
			elif y == 11:
				tone = 3
			image.set_pixel(x, y, trim[_worn(tone, wear.get_pixel(x, y).r)])
	return _finish(image)


## Fluted shaft with a carving every two meters, one meter wide.
func carved_shaft() -> ImageTexture:
	var image: Image = Image.create_empty(16, 64, false, Image.FORMAT_RGBA8)
	var trim: PackedColorArray = _look.trim
	var stone: PackedColorArray = _look.wall
	var wear: Image = _noise(64, 0.08)
	for y: int in 64:
		for x: int in 16:
			var row: int = y % 32
			var pick: Color
			var worn: float = wear.get_pixel(x, y).r
			if row < 12:
				var inside: bool = x >= 4 and x < 12 and row >= 2 and row < 10
				var tone: int = 1
				if inside:
					tone = 0 if _look.carving[row - 2][x - 4] == "#" else 3
				elif row == 0 or x == 0:
					tone = 0
				elif row == 11 or x == 15:
					tone = 3
				pick = trim[_worn(tone, worn)]
			else:
				var flute: int = [0, 1, 1, 3][x % 4]
				pick = stone[_worn(flute, worn)]
			image.set_pixel(x, y, pick)
	for i: int in roundi(3 * _look.wear):
		_crack(image, stone[0])
	return _finish(image)


## Hanging plants, cobwebs or dried roots. Transparent between the strands.
func hanging() -> ImageTexture:
	var image: Image = Image.create_empty(48, 64, false, Image.FORMAT_RGBA8)
	for i: int in 9:
		var x: int = _rng.randi_range(3, 44)
		var tone: Color = _look.strands[_rng.randi() % _look.strands.size()]
		for y: int in _rng.randi_range(18, 62):
			image.set_pixel(clampi(x, 0, 47), y, tone)
			if _rng.randf() < 0.35:
				x += _rng.randi_range(-1, 1)
			if _rng.randf() < _look.leaf_rate:
				var leaf: Color = _look.leaves[_rng.randi() % _look.leaves.size()]
				var side: int = _rng.randi_range(-3, 1)
				for px: int in 3:
					for py: int in 2:
						if _rng.randf() < 0.8:
							image.set_pixel(clampi(x + side + px, 0, 47), mini(y + py, 63), leaf)
	return _finish(image)


func dirt() -> ImageTexture:
	return blotches(_look.dirt)


## Cloudy patches of the first three colors.
func blotches(colors: PackedColorArray) -> ImageTexture:
	var image: Image = Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	var clouds: Image = _noise(64, 0.07)
	for y: int in 64:
		for x: int in 64:
			image.set_pixel(x, y, colors[clampi(int(clouds.get_pixel(x, y).r * 3.0 + _rng.randf_range(-0.35, 0.35)), 0, 2)])
	return _finish(image)


## Shelves full of books, four meters by four.
func books(covers: PackedColorArray, wood: PackedColorArray) -> ImageTexture:
	var image: Image = Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	image.fill(_look.mortar)
	for shelf: int in 5:
		var bottom: int = (shelf + 1) * 12 + 1
		for x: int in 64:
			image.set_pixel(x, bottom, wood[0])
			image.set_pixel(x, bottom + 1, wood[1])
		var x: int = 1
		while x < 61:
			var width: int = _rng.randi_range(2, 4)
			var height: int = _rng.randi_range(6, 10)
			# Gaps are stolen or burnt books.
			if _rng.randf() < 0.82:
				var cover: Color = covers[_rng.randi() % covers.size()]
				for px: int in width:
					for py: int in height:
						var shade: float = 0.35 if px == width - 1 else (0.2 if py == 2 else 0.0)
						image.set_pixel(mini(x + px, 63), bottom - 1 - py, cover.darkened(shade))
			x += width
	return _finish(image)


func _part(limits: Vector2i, left: int) -> int:
	var size: int = _rng.randi_range(limits.x, limits.y)
	return left if left - size < limits.x else size


func _block(image: Image, clouds: Image, stone: PackedColorArray, rect: Rect2i) -> void:
	var size: Vector2i = image.get_size()
	var base: float = _rng.randf_range(0.4, 2.1)
	var right: int = rect.size.x - 2
	var bottom: int = rect.size.y - 2
	for y: int in bottom + 1:
		for x: int in right + 1:
			var edge: bool = x == 0 or y == 0 or x == right or y == bottom
			var corner: bool = (x == 0 or x == right) and (y == 0 or y == bottom)
			if corner or (edge and _rng.randf() < 0.14 * _look.wear):
				continue
			var at: Vector2i = Vector2i((rect.position.x + x) % size.x, (rect.position.y + y) % size.y)
			var tone: float = base + (0.5 - clouds.get_pixelv(at).r) * 3.2 * _look.wear + _rng.randf_range(-0.3, 0.3)
			if y >= bottom - 1 and _rng.randf() < 0.7:
				tone += 0.9
			elif y == 0 and _rng.randf() < 0.45:
				tone -= 0.8
			image.set_pixelv(at, stone[clampi(roundi(tone), 0, stone.size() - 1)])


func _crack(image: Image, light: Color) -> void:
	var size: Vector2i = image.get_size()
	var dark: Color = _look.mortar
	var at: Vector2 = Vector2(_rng.randi() % size.x, _rng.randi() % size.y)
	var angle: float = _rng.randf() * TAU
	for i: int in _rng.randi_range(8, 34):
		var pixel: Vector2i = Vector2i(posmod(int(at.x), size.x), posmod(int(at.y), size.y))
		image.set_pixelv(pixel, dark)
		if _rng.randf() < 0.18:
			image.set_pixel(pixel.x, posmod(pixel.y + 1, size.y), light)
		angle += _rng.randf_range(-0.7, 0.7)
		at += Vector2.from_angle(angle)


func _drip(image: Image) -> void:
	var size: Vector2i = image.get_size()
	var x: int = _rng.randi() % size.x
	var y: int = _rng.randi() % size.y
	var width: int = _rng.randi_range(1, 4)
	for i: int in _rng.randi_range(10, 40):
		for side: int in width:
			if _rng.randf() < 0.85:
				var at: Vector2i = Vector2i((x + side) % size.x, (y + i) % size.y)
				image.set_pixelv(at, image.get_pixelv(at).darkened(0.24))


func _grow(image: Image, size: int) -> void:
	if _look.growth_cover <= 0.0:
		return
	var patches: Image = _noise(size, 0.035)
	var limit: float = 1.0 - _look.growth_cover
	for y: int in size:
		for x: int in size:
			var depth: float = patches.get_pixel(x, y).r + _rng.randf_range(-0.07, 0.07) - limit
			if depth > 0.0:
				image.set_pixel(x, y, _look.growth[clampi(int(_rng.randf_range(0.0, 2.2) + depth * 2.0), 0, 2)])


func _worn(tone: int, wear: float) -> int:
	if wear > 0.74 and _look.wear > 0.0:
		return 2 if _rng.randf() < 0.7 else 3
	return clampi(tone + (1 if _rng.randf() < 0.16 * _look.wear else 0), 0, 3)


func _noise(size: int, frequency: float) -> Image:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = _rng.randi() % 10000
	noise.frequency = frequency
	return noise.get_seamless_image(size, size)


func _finish(image: Image) -> ImageTexture:
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

class_name CryptLook
extends RefCounted
## Art direction variants of the crypt: palette, light and hand-painted looking textures.
## The environment variable CRYPT_LOOK picks one for screenshots.

enum Look { CLEAN, UMBER, ASH, BONE }

const DENSITY: float = 16.0
const NAMES: Array[String] = ["Eredeti", "Umbra", "Hamu", "Csontkápolna"]
## Tones run from light to dark.
const PALETTES: Dictionary[Look, Dictionary] = {
	Look.UMBER: {
		&"wall": ["7d7352", "665d44", "504936", "3d382a"], &"floor": ["61543e", "4f4433", "3f3629", "302a20"], &"trim": ["b98d47", "93692f", "6a4a24", "35261a"],
		&"mortar": "1f1b15", &"growth": ["6b7434", "4f5a2a", "384220"], &"dirt": ["6b4a30", "573b27", "42301f"], &"cover": 0.30,
		&"strand": ["3d4a22"], &"leaf": ["76803a", "56632c", "3c4822"], &"leaf_rate": 0.75,
		&"ambient": "5a5a40", &"ambient_energy": 0.7, &"fog": "0b0c16", &"torch": "ffc878", &"moon": "c9d6a0", &"tint": "fff0c4", &"wet": 0.0,
	},
	Look.ASH: {
		&"wall": ["6c6e70", "54575a", "3e4144", "2b2d30"], &"floor": ["4d5154", "3c4043", "2d3033", "202225"], &"trim": ["8d8a80", "67655e", "47453f", "1d1c1b"],
		&"mortar": "0e0f11", &"growth": ["6b3a22", "52301f", "3a241a"], &"dirt": ["2c2826", "221f1e", "191716"], &"cover": 0.18,
		&"strand": ["a9a69a", "7d7b73"], &"leaf": ["8f8c82"], &"leaf_rate": 0.03,
		&"ambient": "4a5c7c", &"ambient_energy": 0.75, &"fog": "05070b", &"torch": "ffb070", &"moon": "9db6d6", &"tint": "dfe6ee", &"wet": 1.0,
	},
	Look.BONE: {
		&"wall": ["6e5f52", "564a41", "413731", "2e2724"], &"floor": ["51443c", "40362f", "302824", "221c1a"], &"trim": ["cdbd97", "a08f6c", "6e5f47", "1c1412"],
		&"mortar": "140d0c", &"growth": ["6a1f1b", "4d1715", "34100f"], &"dirt": ["4a1614", "381110", "270c0c"], &"cover": 0.24,
		&"strand": ["5a2320", "3c1716"], &"leaf": ["7a2a24", "521b19"], &"leaf_rate": 0.25,
		&"ambient": "5b3c3c", &"ambient_energy": 0.42, &"fog": "0d0507", &"torch": "ffb888", &"moon": "d9b9a0", &"tint": "ffe2cc", &"wet": 0.35,
	},
}
## Carvings, 8 by 8 pixels: a meander, gothic arches, skulls.
const CARVINGS: Dictionary[Look, Array] = {
	Look.UMBER: ["#######.", "#.....#.", "#.###.#.", "#.#.#.#.", "#.#...#.", "#.#####.", "#.......", "########"],
	Look.ASH: ["...##...", "..####..", ".##..##.", ".#....#.", ".#....#.", ".#....#.", ".#....#.", "########"],
	Look.BONE: [".#####..", "#######.", "#..#..#.", "#..#..#.", "###.###.", ".#####..", ".#.#.#..", "........"],
}

static var current: Look = clampi(int(OS.get_environment("CRYPT_LOOK")) if OS.has_environment("CRYPT_LOOK") else Look.UMBER, 0, 3) as Look

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _palette: Dictionary


static func painted() -> bool:
	return current != Look.CLEAN


static func cycle() -> void:
	current = ((current + 1) % NAMES.size()) as Look


static func color(key: StringName) -> Color:
	return Color(PALETTES[current][key] as String)


static func number(key: StringName) -> float:
	return PALETTES[current][key]


func _init() -> void:
	_palette = PALETTES[current]
	_rng.seed = 41


func tones(key: StringName) -> Array[Color]:
	var out: Array[Color] = []
	for code: String in _palette[key]:
		out.append(Color(code))
	return out


## Irregular stone blocks with chipped edges, blotches, cracks, drips and growth.
func masonry(key: StringName, rows: Vector2i, widths: Vector2i, cracks: int, drips: int) -> ImageTexture:
	const SIZE: int = 128
	var image: Image = Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	image.fill(Color(_palette[&"mortar"] as String))
	var stone: Array[Color] = tones(key)
	var blotches: Image = _noise(SIZE, 0.05)
	var y: int = 0
	while y < SIZE:
		var height: int = _part(rows, SIZE - y)
		var x: int = 0
		var shift: int = _rng.randi_range(0, widths.y)
		while x < SIZE:
			var width: int = _part(widths, SIZE - x)
			_block(image, blotches, stone, Rect2i(x + shift, y, width, height))
			x += width
		y += height
	for i: int in drips:
		_drip(image)
	for i: int in cracks:
		_crack(image, stone[0])
	_grow(image, SIZE)
	return _finish(image)


## Worn carved band, one meter high.
func carved_band() -> ImageTexture:
	var image: Image = Image.create_empty(64, 16, false, Image.FORMAT_RGBA8)
	var trim: Array[Color] = tones(&"trim")
	var wear: Image = _noise(64, 0.09)
	var carving: Array = CARVINGS[current]
	for y: int in 16:
		for x: int in 64:
			var tone: int = 1
			if y == 0 or y == 13:
				tone = 0
			elif y == 2 or y == 12 or y == 15:
				tone = 3
			elif y >= 3 and y <= 10:
				tone = 0 if (carving[y - 3] as String)[x % 8] == "#" else 3
			elif y == 11:
				tone = 3
			image.set_pixel(x, y, trim[_worn(tone, wear.get_pixel(x, y).r)])
	return _finish(image)


## Fluted shaft with a carving every two meters, one meter wide.
func carved_shaft() -> ImageTexture:
	var image: Image = Image.create_empty(16, 64, false, Image.FORMAT_RGBA8)
	var trim: Array[Color] = tones(&"trim")
	var stone: Array[Color] = tones(&"wall")
	var wear: Image = _noise(64, 0.08)
	var carving: Array = CARVINGS[current]
	for y: int in 64:
		for x: int in 16:
			var row: int = y % 32
			var pick: Color
			var worn: float = wear.get_pixel(x, y).r
			if row < 12:
				var inside: bool = x >= 4 and x < 12 and row >= 2 and row < 10
				var tone: int = 1
				if inside:
					tone = 0 if (carving[row - 2] as String)[x - 4] == "#" else 3
				elif row == 0 or x == 0:
					tone = 0
				elif row == 11 or x == 15:
					tone = 3
				pick = trim[_worn(tone, worn)]
			else:
				var flute: int = [0, 1, 1, 3][x % 4]
				pick = stone[_worn(flute, worn)]
			image.set_pixel(x, y, pick)
	for i: int in 3:
		_crack(image, stone[0])
	return _finish(image)


## Hanging plants, cobwebs or dried roots. Transparent between the strands.
func hanging() -> ImageTexture:
	var image: Image = Image.create_empty(48, 64, false, Image.FORMAT_RGBA8)
	var strands: Array[Color] = tones(&"strand")
	var leaves: Array[Color] = tones(&"leaf")
	for i: int in 9:
		var x: int = _rng.randi_range(3, 44)
		var tone: Color = strands[_rng.randi() % strands.size()]
		for y: int in _rng.randi_range(18, 62):
			image.set_pixel(clampi(x, 0, 47), y, tone)
			if _rng.randf() < 0.35:
				x += _rng.randi_range(-1, 1)
			if _rng.randf() < number(&"leaf_rate"):
				var leaf: Color = leaves[_rng.randi() % leaves.size()]
				var side: int = _rng.randi_range(-3, 1)
				for px: int in 3:
					for py: int in 2:
						if _rng.randf() < 0.8:
							image.set_pixel(clampi(x + side + px, 0, 47), mini(y + py, 63), leaf)
	return _finish(image)


func dirt() -> ImageTexture:
	var image: Image = Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	var blotches: Image = _noise(64, 0.07)
	var earth: Array[Color] = tones(&"dirt")
	for y: int in 64:
		for x: int in 64:
			image.set_pixel(x, y, earth[clampi(int(blotches.get_pixel(x, y).r * 3.0 + _rng.randf_range(-0.35, 0.35)), 0, 2)])
	return _finish(image)


func _part(limits: Vector2i, left: int) -> int:
	var size: int = _rng.randi_range(limits.x, limits.y)
	return left if left - size < limits.x else size


func _block(image: Image, blotches: Image, stone: Array[Color], rect: Rect2i) -> void:
	var size: Vector2i = image.get_size()
	var base: float = _rng.randf_range(0.4, 2.1)
	var right: int = rect.size.x - 2
	var bottom: int = rect.size.y - 2
	for y: int in bottom + 1:
		for x: int in right + 1:
			var edge: bool = x == 0 or y == 0 or x == right or y == bottom
			var corner: bool = (x == 0 or x == right) and (y == 0 or y == bottom)
			if corner or (edge and _rng.randf() < 0.14):
				continue
			var at: Vector2i = Vector2i((rect.position.x + x) % size.x, (rect.position.y + y) % size.y)
			var tone: float = base + (0.5 - blotches.get_pixelv(at).r) * 3.2 + _rng.randf_range(-0.3, 0.3)
			if y >= bottom - 1 and _rng.randf() < 0.7:
				tone += 0.9
			elif y == 0 and _rng.randf() < 0.45:
				tone -= 0.8
			image.set_pixelv(at, stone[clampi(roundi(tone), 0, stone.size() - 1)])


func _crack(image: Image, light: Color) -> void:
	var size: Vector2i = image.get_size()
	var dark: Color = Color(_palette[&"mortar"] as String)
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
	var patches: Image = _noise(size, 0.035)
	var growth: Array[Color] = tones(&"growth")
	var limit: float = 1.0 - number(&"cover")
	for y: int in size:
		for x: int in size:
			var depth: float = patches.get_pixel(x, y).r + _rng.randf_range(-0.07, 0.07) - limit
			if depth > 0.0:
				image.set_pixel(x, y, growth[clampi(int(_rng.randf_range(0.0, 2.2) + depth * 2.0), 0, 2)])


func _worn(tone: int, wear: float) -> int:
	if wear > 0.74:
		return 2 if _rng.randf() < 0.7 else 3
	return clampi(tone + (1 if _rng.randf() < 0.16 else 0), 0, 3)


func _noise(size: int, frequency: float) -> Image:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = _rng.randi() % 10000
	noise.frequency = frequency
	return noise.get_seamless_image(size, size)


func _finish(image: Image) -> ImageTexture:
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

class_name HudStone
extends RefCounted
## Paints the mossy stone frames and the blotchy fillings of the HUD, one texel for one HUD pixel.
## What a place looks like depends only on the place. So a longer bar is a longer stone, nothing is
## stretched, and the cracks stay where they were.

## The width of the frame around the inside.
const BORDER: int = 3
## Wear is decided for every stretch of this length along an edge.
const STRETCH: int = 8
## Stones end at least this far from a corner, so the corners stay whole.
const CORNER: int = 4

enum Edge { TOP, BOTTOM, LEFT, RIGHT }

var _look: HudLook


func _init(look: HudLook) -> void:
	_look = look


## A frame with a hollow inside of this size. The picture is larger by the border on every side.
func frame(inside: Vector2i) -> ImageTexture:
	var size: Vector2i = inside + Vector2i.ONE * BORDER * 2
	var image: Image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.fill(_look.outline)
	image.fill_rect(Rect2i(1, 1, size.x - 2, size.y - 2), _look.stone[1])
	image.fill_rect(Rect2i(1, 1, size.x - 2, 1), _look.stone[0])
	image.fill_rect(Rect2i(1, 1, 1, size.y - 2), _look.stone[0])
	image.fill_rect(Rect2i(1, size.y - 2, size.x - 2, 1), _look.stone[2])
	image.fill_rect(Rect2i(size.x - 2, 2, 1, size.y - 3), _look.stone[2])
	image.fill_rect(Rect2i(Vector2i.ONE * BORDER, inside), _look.hollow[1])
	image.fill_rect(Rect2i(BORDER, BORDER, inside.x, 1), _look.hollow[0])
	for edge: Edge in [Edge.TOP, Edge.BOTTOM, Edge.LEFT, Edge.RIGHT] as Array[Edge]:
		_wear(image, edge)
	return ImageTexture.create_from_image(image)


## The colored part of a bar. tones: see HudLook.
func filling(tones: PackedColorArray, size: Vector2i) -> ImageTexture:
	var image: Image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.fill(tones[1])
	image.fill_rect(Rect2i(0, 0, size.x, 1), tones[0])
	image.fill_rect(Rect2i(0, size.y - 1, size.x, 1), tones[3])
	for y: int in range(1, size.y - 1):
		for x: int in size.x:
			var random: RandomNumberGenerator = _random(&"blotch", x, y)
			if random.randf() < _look.blotch_rate:
				for i: int in random.randi_range(1, 3):
					if x + i < size.x:
						image.set_pixel(x + i, y, tones[2])
	return ImageTexture.create_from_image(image)


func _wear(image: Image, edge: Edge) -> void:
	var length: int = image.get_width() if edge <= Edge.BOTTOM else image.get_height()
	var start: int = CORNER
	while start < length - CORNER:
		var random: RandomNumberGenerator = _random(&"wear", start, edge)
		# Drawn in any case, so one rate does not move the others.
		var cracked: bool = random.randf() < _look.crack_rate
		var chipped: bool = random.randf() < _look.chip_rate
		var mossy: bool = random.randf() < _look.moss_rate * (1.0 if edge != Edge.TOP else _look.top_moss_share)
		var crack_at: int = start + random.randi_range(0, STRETCH - 1)
		var chip_at: int = start + random.randi_range(0, STRETCH - 2)
		var moss_at: int = start + random.randi_range(0, 3)
		var moss_length: int = random.randi_range(_look.moss_length.x, _look.moss_length.y)
		var last: int = length - CORNER - 1
		if mossy:
			for i: int in range(moss_at, mini(moss_at + moss_length, last + 1)):
				_paint(image, edge, i, 1, _look.moss[0 if i % 3 != 0 else 1])
				if i == moss_at + 1:
					_paint(image, edge, i, 2, _look.moss[1])
		if cracked and crack_at <= last:
			_paint(image, edge, crack_at, 1, _look.crack)
			_paint(image, edge, crack_at, 2, _look.crack)
		if chipped and chip_at + 1 <= last:
			# A piece of the edge is missing, the outline goes around it.
			for i: int in 2:
				_paint(image, edge, chip_at + i, 0, Color.TRANSPARENT)
				_paint(image, edge, chip_at + i, 1, _look.outline)
		start += STRETCH


## along: the place on the edge, depth: from the outside inwards.
func _paint(image: Image, edge: Edge, along: int, depth: int, color: Color) -> void:
	match edge:
		Edge.TOP:
			image.set_pixel(along, depth, color)
		Edge.BOTTOM:
			image.set_pixel(along, image.get_height() - 1 - depth, color)
		Edge.LEFT:
			image.set_pixel(depth, along, color)
		Edge.RIGHT:
			image.set_pixel(image.get_width() - 1 - depth, along, color)


func _random(purpose: StringName, along: int, across: int) -> RandomNumberGenerator:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = hash([_look.texture_seed, purpose, along, across])
	return random

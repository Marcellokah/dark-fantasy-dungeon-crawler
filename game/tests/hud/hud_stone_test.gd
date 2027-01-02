extends GdUnitTestSuite
## Criterion 6 of docs/specs/010-hud.md: whole pixels and no blurred colors.

const LOOK: HudLook = preload("res://assets/hud/mossy_stone.tres")

var _stone: HudStone


func before_test() -> void:
	_stone = HudStone.new(LOOK)


func _colors(texture: ImageTexture) -> Dictionary[String, bool]:
	var found: Dictionary[String, bool] = {}
	var image: Image = texture.get_image()
	for y: int in image.get_height():
		for x: int in image.get_width():
			if image.get_pixel(x, y).a > 0.0:
				found[image.get_pixel(x, y).to_html()] = true
	return found


func test_a_pixel_is_whole_at_every_size(height: int, pixel: int, font_pixel: int, test_parameters: Array = [
	[720, 4, 2], [1080, 6, 3], [1440, 8, 4], [800, 4, 2], [1079, 5, 2], [360, 2, 1], [180, 1, 1], [100, 1, 1],
]) -> void:
	assert_int(HudScale.pixel(height)).is_equal(pixel)
	assert_int(HudScale.font_pixel(height)).is_equal(font_pixel)


func test_only_colors_of_the_look() -> void:
	var allowed: Array = LOOK.colors().map(func(color: Color) -> String: return color.to_html())
	for texture: ImageTexture in [_stone.frame(Vector2i(150, 6)), _stone.filling(LOOK.health, Vector2i(150, 6)),
			_stone.filling(LOOK.stamina, Vector2i(150, 4)), _stone.filling(LOOK.lost, Vector2i(150, 6))] as Array[ImageTexture]:
		for color: String in _colors(texture):
			assert_array(allowed).contains([color])


func test_the_stone_is_old_and_mossy() -> void:
	var found: Dictionary[String, bool] = _colors(_stone.frame(Vector2i(90, 6)))
	assert_dict(found).contains_keys([LOOK.crack.to_html(), LOOK.moss[0].to_html()])
	# The edge is chipped, but the corners are whole.
	var image: Image = _stone.frame(Vector2i(90, 6)).get_image()
	var chips: int = 0
	for x: int in image.get_width():
		chips += 1 if image.get_pixel(x, 0).a == 0.0 else 0
	assert_int(chips).is_between(2, 40)
	assert_float(image.get_pixel(0, 0).a).is_equal(1.0)
	assert_float(image.get_pixel(95, 11).a).is_equal(1.0)


func test_the_filling_is_blotchy() -> void:
	assert_dict(_colors(_stone.filling(LOOK.health, Vector2i(90, 6)))).has_size(4)


func test_a_longer_bar_continues_the_same_stone() -> void:
	for paint: Callable in [_stone.frame, func(size: Vector2i) -> ImageTexture: return _stone.filling(LOOK.health, size)] as Array[Callable]:
		var short: Image = (paint.call(Vector2i(90, 6)) as ImageTexture).get_image()
		var long: Image = (paint.call(Vector2i(150, 6)) as ImageTexture).get_image()
		var same: Rect2i = Rect2i(0, 0, 80, short.get_height())
		assert_array(short.get_region(same).get_data()).is_equal(long.get_region(same).get_data())


func test_the_stone_does_not_repeat() -> void:
	var image: Image = _stone.frame(Vector2i(170, 6)).get_image()
	assert_array(image.get_region(Rect2i(4, 0, 64, 12)).get_data()).is_not_equal(image.get_region(Rect2i(68, 0, 64, 12)).get_data())


func test_works_at_the_smallest_sizes() -> void:
	assert_vector(Vector2(_stone.frame(Vector2i(1, 1)).get_size())).is_equal(Vector2(7, 7))
	assert_vector(Vector2(_stone.filling(LOOK.health, Vector2i(1, 1)).get_size())).is_equal(Vector2(1, 1))


func test_every_wear_rate_matters(rate: StringName, color: Color, test_parameters: Array = [
	[&"crack_rate", LOOK.crack], [&"moss_rate", LOOK.moss[0]],
]) -> void:
	var clean: HudLook = LOOK.duplicate()
	clean.set(rate, 0.0)
	assert_bool(_colors(HudStone.new(clean).frame(Vector2i(170, 6))).has(color.to_html())).is_false()


func test_the_corners_are_always_whole() -> void:
	var worn: HudLook = LOOK.duplicate()
	worn.chip_rate = 1.0
	for texture_seed: int in 30:
		worn.texture_seed = texture_seed
		var image: Image = HudStone.new(worn).frame(Vector2i(20 + texture_seed, 6)).get_image()
		var last: Vector2i = image.get_size() - Vector2i.ONE
		for i: int in 4:
			for corner: Vector2i in [Vector2i(i, 0), Vector2i(last.x - i, 0), Vector2i(0, i), Vector2i(last.x, last.y - i)] as Array[Vector2i]:
				assert_float(image.get_pixelv(corner).a).is_equal(1.0)

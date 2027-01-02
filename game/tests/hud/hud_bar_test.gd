extends GdUnitTestSuite
## The bar as a node: its size in screen pixels and what it must not do.

const LOOK: HudLook = preload("res://assets/hud/mossy_stone.tres")

var _window: SubViewport
var _bar: HudBar


func before_test() -> void:
	_window = auto_free(SubViewport.new())
	_window.size = Vector2i(1280, 720)
	add_child(_window)
	_bar = HudBar.new()
	_bar.look = LOOK
	_bar.length = 90
	_window.add_child(_bar)


func test_grows_in_whole_pixels_with_the_window(window: Vector2i, expected: Vector2, test_parameters: Array = [
	[Vector2i(1280, 720), Vector2(384, 48)], [Vector2i(1920, 1080), Vector2(576, 72)], [Vector2i(2560, 1440), Vector2(768, 96)],
]) -> void:
	_window.size = window
	assert_vector(_bar.size).is_equal(expected)


func test_a_longer_bar_is_a_larger_node() -> void:
	_bar.length = 150
	assert_vector(_bar.size).is_equal(Vector2(624, 48))


func test_neither_blurs_nor_takes_the_mouse() -> void:
	assert_int(_bar.texture_filter).is_equal(CanvasItem.TEXTURE_FILTER_NEAREST)
	assert_int(_bar.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)

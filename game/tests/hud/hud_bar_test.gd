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


func test_an_empty_bar_shrinks_and_comes_back() -> void:
	_bar.length = 0
	assert_vector(_bar.size).is_equal(Vector2(24, 48))
	_bar.length = 90
	assert_vector(_bar.size).is_equal(Vector2(384, 48))


func test_follows_the_window_again_after_it_was_out_of_the_tree() -> void:
	_window.remove_child(_bar)
	_window.size = Vector2i(1920, 1080)
	_window.add_child(_bar)
	assert_vector(_bar.size).is_equal(Vector2(576, 72))
	_window.size = Vector2i(2560, 1440)
	assert_vector(_bar.size).is_equal(Vector2(768, 96))


func test_can_be_made_thicker_later() -> void:
	_bar.thickness = 10
	assert_vector(_bar.size).is_equal(Vector2(384, 64))


func test_the_lost_part_begins_where_the_filled_part_ends() -> void:
	_bar.filled = 40
	_bar.lost_until = 60
	assert_that(_bar.filled_part()).is_equal(Rect2i(0, 0, 40, 6))
	assert_that(_bar.lost_part()).is_equal(Rect2i(40, 0, 20, 6))
	_bar.lost_until = 30
	assert_bool(_bar.lost_part().has_area()).is_false()
	_bar.filled = 500
	assert_that(_bar.filled_part()).is_equal(Rect2i(0, 0, 90, 6))


func test_the_parts_lie_on_the_pixels_of_the_frame() -> void:
	_bar.filled = 40
	_bar.lost_until = 60
	assert_that(_bar.on_screen(_bar.filled_part())).is_equal(Rect2i(12, 12, 160, 24))
	assert_that(_bar.on_screen(_bar.lost_part())).is_equal(Rect2i(172, 12, 80, 24))


func test_draws_each_part_in_its_own_place() -> void:
	_bar.filled = 40
	_bar.lost_until = 60
	var parts: Dictionary[Texture2D, Rect2i] = _bar.drawn_parts()
	assert_that(parts[_bar._filling]).is_equal(Rect2i(0, 0, 40, 6))
	assert_that(parts[_bar._lost]).is_equal(Rect2i(40, 0, 20, 6))

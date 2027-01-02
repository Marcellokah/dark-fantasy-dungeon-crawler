extends GdUnitTestSuite
## Spec 003: how coarse the picture is at each window size.


func test_block_size_follows_the_window_height() -> void:
	assert_int(PixelScreen.block_size(720, 360)).is_equal(2)
	assert_int(PixelScreen.block_size(1080, 360)).is_equal(3)
	assert_int(PixelScreen.block_size(64, 360)).is_equal(1)


func test_screen_sets_the_block_size_and_follows_resizing() -> void:
	var window: SubViewport = auto_free(SubViewport.new())
	window.size = Vector2i(1280, 720)
	add_child(window)
	var screen: PixelScreen = PixelScreen.new()
	window.add_child(screen)
	assert_float(_block(screen)).is_equal(2.0)
	window.size = Vector2i(1920, 1080)
	assert_float(_block(screen)).is_equal(3.0)
	window.size = Vector2i(1280, 720)
	assert_float(_block(screen)).is_equal(2.0)
	# Wide windows are measured by their height.
	window.size = Vector2i(2560, 1080)
	assert_float(_block(screen)).is_equal(3.0)


func _block(screen: PixelScreen) -> float:
	var cover: ColorRect = screen.get_child(0)
	return (cover.material as ShaderMaterial).get_shader_parameter(&"block")

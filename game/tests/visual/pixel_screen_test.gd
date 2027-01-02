extends GdUnitTestSuite
## Spec 003: how coarse the picture is at each window size.


func test_block_size_follows_the_window_height() -> void:
	assert_int(PixelScreen.block_size(720, 360)).is_equal(2)
	assert_int(PixelScreen.block_size(1080, 360)).is_equal(3)
	assert_int(PixelScreen.block_size(64, 360)).is_equal(1)

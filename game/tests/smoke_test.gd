extends GdUnitTestSuite
## Proves that the project boots and the test pipeline itself works.


func test_main_scene_loads() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	assert_object(packed).is_not_null()
	var main: Node = auto_free(packed.instantiate())
	assert_str(main.name).is_equal("Main")

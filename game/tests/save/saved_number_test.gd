extends GdUnitTestSuite


func test_whole_numbers_are_kept_up_to_the_exact_limit() -> void:
	for value: int in [0, 1, 450, SavedNumber.MAXIMUM]:
		assert_int(SavedNumber.whole(value)).is_equal(value)
		assert_int(SavedNumber.whole(float(value))).is_equal(value)


func test_anything_else_is_refused() -> void:
	for value: Variant in [-1, -5, -1.0, 1.5, SavedNumber.MAXIMUM + 1, 9007199254740994.0, NAN, INF, -INF, "7", true, null, []]:
		assert_int(SavedNumber.whole(value)).override_failure_message("value %s" % [value]).is_equal(-1)

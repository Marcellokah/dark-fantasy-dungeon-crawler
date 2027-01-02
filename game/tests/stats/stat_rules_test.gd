extends GdUnitTestSuite


func test_damage_after_defence(raw: float, defence: float, expected: int, test_parameters: Array = [
	[100.0, 0.0, 100],
	[100.0, 30.0, 77],
	[100.0, 60.0, 63],
	[100.0, 100.0, 50],
	[100.0, 100000.0, 0],
	[0.0, 30.0, 0],
	[-50.0, 30.0, 0],
]) -> void:
	assert_int(StatRules.new().damage_after_defence(raw, defence)).is_equal(expected)


func test_negative_defence_counts_as_none() -> void:
	assert_int(StatRules.new().damage_after_defence(100.0, -100.0)).is_equal(100)
	assert_int(StatRules.new().damage_after_defence(100.0, -40.0)).is_equal(100)


func test_defence_strength_can_be_tuned() -> void:
	var rules: StatRules = StatRules.new()
	rules.half_damage_defence = 50.0
	assert_int(rules.damage_after_defence(100.0, 50.0)).is_equal(50)

extends GdUnitTestSuite

const RULES: BrewingRules = preload("res://src/brewing/brewing_rules.tres")

var _healing: Plant = RULES.plant(&"bloodmoss")
var _ashroot: Plant = RULES.plant(&"ashroot")
var _bonebloom: Plant = RULES.plant(&"bonebloom")
var _belt: PotionBelt


func before_test() -> void:
	_belt = PotionBelt.new(RULES)


func _fill(potions: Array[Plant]) -> void:
	for plant: Plant in potions:
		assert_bool(_belt.add(plant)).is_true()


func test_starts_empty() -> void:
	assert_int(_belt.size()).is_equal(0)
	assert_object(_belt.selected).is_null()
	_belt.select_next()
	assert_object(_belt.selected).is_null()
	assert_bool(_belt.take(_healing)).is_false()


func test_holds_four_potions_of_any_kind() -> void:
	_fill([_healing, _healing, _ashroot])
	assert_bool(_belt.is_full()).is_false()
	_fill([_healing])
	assert_bool(_belt.is_full()).is_true()
	assert_bool(_belt.add(_ashroot)).is_false()
	assert_int(_belt.size()).is_equal(4)
	assert_int(_belt.count(_healing)).is_equal(3)
	assert_int(_belt.count(_ashroot)).is_equal(1)


func test_the_first_potion_is_selected_and_stays_so() -> void:
	_fill([_ashroot, _healing])
	assert_object(_belt.selected).is_same(_ashroot)


func test_selection_goes_around_the_kinds() -> void:
	_fill([_healing, _healing, _ashroot, _bonebloom])
	var seen: Array[Plant] = []
	for i: int in 3:
		_belt.select_next()
		seen.append(_belt.selected)
	assert_array(seen).is_equal([_ashroot, _bonebloom, _healing])


func test_selection_stays_while_any_is_left() -> void:
	_fill([_healing, _ashroot, _healing])
	assert_bool(_belt.take(_healing)).is_true()
	assert_int(_belt.count(_healing)).is_equal(1)
	assert_object(_belt.selected).is_same(_healing)


func test_the_next_kind_is_selected_when_one_runs_out() -> void:
	_fill([_healing, _ashroot, _bonebloom])
	_belt.select_next()
	_belt.take(_ashroot)
	assert_object(_belt.selected).is_same(_bonebloom)
	_belt.take(_bonebloom)
	assert_object(_belt.selected).is_same(_healing)
	_belt.take(_healing)
	assert_object(_belt.selected).is_null()


func test_drinking_does_not_reorder_the_kinds() -> void:
	_fill([_healing, _ashroot, _healing, _bonebloom])
	_belt.take(_healing)
	_belt.select_next()
	assert_object(_belt.selected).is_same(_ashroot)


func test_taking_another_kind_keeps_the_selection() -> void:
	_fill([_healing, _ashroot, _bonebloom])
	_belt.take(_ashroot)
	assert_object(_belt.selected).is_same(_healing)


func test_listeners_see_the_final_state() -> void:
	var seen: Array[Array] = []
	_belt.changed.connect(func() -> void: seen.append([_belt.size(), _belt.selected]))
	_fill([_healing, _ashroot])
	_belt.select_next()
	_belt.take(_ashroot)
	assert_array(seen).is_equal([[1, _healing], [2, _healing], [2, _ashroot], [1, _healing]])

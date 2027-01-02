extends GdUnitTestSuite

const RULES: BrewingRules = preload("res://src/brewing/brewing_rules.tres")
const MAX_HEALTH: StatModifier.Stat = StatModifier.Stat.MAX_HEALTH
const DAMAGE: StatModifier.Stat = StatModifier.Stat.DAMAGE

var _bloodmoss: Plant = RULES.plant(&"bloodmoss")
var _ashroot: Plant = RULES.plant(&"ashroot")
var _bonebloom: Plant = RULES.plant(&"bonebloom")
var _mistgrass: Plant = RULES.plant(&"mistgrass")
var _moonberry: Plant = RULES.plant(&"moonberry")
var _sheet: StatSheet
var _health: Health
var _pouch: PlantPouch
var _belt: PotionBelt
var _foods: FoodEffects
var _cooking: Cooking


func before_test() -> void:
	_sheet = StatSheet.new({MAX_HEALTH: 100.0, DAMAGE: 100.0})
	_health = Health.new(_sheet)
	_pouch = PlantPouch.new()
	_belt = PotionBelt.new(RULES)
	_foods = FoodEffects.new(_sheet, _health, RULES)
	_cooking = Cooking.new(_pouch, _belt, _foods, RULES)


func _assert_health(current: int, maximum: int) -> void:
	assert_int(_health.current).is_equal(current)
	assert_int(_health.maximum()).is_equal(maximum)


func test_pouch_counts_each_plant_without_a_limit() -> void:
	assert_int(_pouch.count(_ashroot)).is_equal(0)
	_pouch.add(_ashroot)
	_pouch.add(_ashroot, 500)
	_pouch.add(_moonberry)
	assert_int(_pouch.count(_ashroot)).is_equal(501)
	assert_int(_pouch.count(_moonberry)).is_equal(1)


func test_pouch_gives_all_or_nothing_and_tells_changes() -> void:
	var seen: Array[int] = []
	_pouch.changed.connect(func() -> void: seen.append(_pouch.count(_ashroot)))
	_pouch.add(_ashroot, 2)
	assert_bool(_pouch.take(_ashroot, 3)).is_false()
	assert_bool(_pouch.take(_ashroot, 2)).is_true()
	assert_bool(_pouch.take(_ashroot)).is_false()
	assert_array(seen).is_equal([2, 0])


func test_two_bloodmoss_make_one_healing_potion() -> void:
	_pouch.add(_bloodmoss, 2)
	assert_int(_cooking.potion_problem(_bloodmoss)).is_equal(Cooking.Problem.NONE)
	assert_bool(_cooking.brew(_bloodmoss)).is_true()
	assert_int(_pouch.count(_bloodmoss)).is_equal(0)
	assert_int(_belt.count(_bloodmoss)).is_equal(1)
	assert_int(_belt.size()).is_equal(1)


func test_one_plant_is_too_few_for_a_potion() -> void:
	_pouch.add(_bloodmoss)
	_pouch.add(_ashroot, 5)
	assert_int(_cooking.potion_problem(_bloodmoss)).is_equal(Cooking.Problem.TOO_FEW_PLANTS)
	assert_bool(_cooking.brew(_bloodmoss)).is_false()
	assert_int(_pouch.count(_bloodmoss)).is_equal(1)
	assert_int(_belt.size()).is_equal(0)


func test_full_belt_keeps_the_plants() -> void:
	_pouch.add(_bloodmoss, 4)
	_pouch.add(_ashroot, 6)
	for i: int in 3:
		assert_bool(_cooking.brew(_ashroot)).is_true()
	assert_bool(_cooking.brew(_bloodmoss)).is_true()
	assert_int(_cooking.potion_problem(_bloodmoss)).is_equal(Cooking.Problem.BELT_FULL)
	assert_bool(_cooking.brew(_bloodmoss)).is_false()
	assert_int(_pouch.count(_bloodmoss)).is_equal(2)
	assert_int(_belt.size()).is_equal(4)


func test_bloodmoss_food_raises_current_and_maximum_health() -> void:
	_health.hit(50.0)
	_pouch.add(_bloodmoss)
	assert_bool(_cooking.eat(_bloodmoss)).is_true()
	_assert_health(65, 115)
	assert_int(_pouch.count(_bloodmoss)).is_equal(0)


func test_worn_off_food_cuts_health_to_the_maximum() -> void:
	_pouch.add(_bloodmoss)
	_cooking.eat(_bloodmoss)
	_health.hit(5.0)
	_assert_health(110, 115)
	_foods.wear_off()
	_assert_health(100, 100)


func test_fourth_food_is_refused_until_the_next_rest_room() -> void:
	for plant: Plant in RULES.plants:
		_pouch.add(plant)
	for plant: Plant in [_ashroot, _bonebloom, _mistgrass]:
		assert_bool(_cooking.eat(plant)).is_true()
	assert_int(_cooking.food_problem(_moonberry)).is_equal(Cooking.Problem.TOO_MANY_FOODS)
	assert_bool(_cooking.eat(_moonberry)).is_false()
	assert_int(_pouch.count(_moonberry)).is_equal(1)
	assert_array(_foods.active()).is_equal([_ashroot, _bonebloom, _mistgrass])
	assert_float(_sheet.value(DAMAGE)).is_equal_approx(110.0, 0.001)
	_foods.wear_off()
	assert_array(_foods.active()).is_empty()
	assert_float(_sheet.value(DAMAGE)).is_equal(100.0)
	assert_float(_sheet.value(StatModifier.Stat.DEFENCE)).is_equal(0.0)
	assert_bool(_cooking.eat(_moonberry)).is_true()


func test_the_same_food_is_refused_while_it_lasts() -> void:
	_pouch.add(_ashroot, 3)
	_cooking.eat(_ashroot)
	assert_int(_cooking.food_problem(_ashroot)).is_equal(Cooking.Problem.ALREADY_EATEN)
	assert_bool(_cooking.eat(_ashroot)).is_false()
	assert_int(_pouch.count(_ashroot)).is_equal(2)
	_foods.wear_off()
	assert_bool(_cooking.eat(_ashroot)).is_true()


func test_food_needs_a_plant() -> void:
	assert_int(_cooking.food_problem(_ashroot)).is_equal(Cooking.Problem.TOO_FEW_PLANTS)
	assert_bool(_cooking.eat(_ashroot)).is_false()
	assert_array(_foods.active()).is_empty()


func test_food_listeners_see_the_new_foods() -> void:
	var seen: Array[int] = []
	_foods.changed.connect(func() -> void: seen.append(_foods.active().size()))
	_pouch.add(_ashroot)
	_cooking.eat(_ashroot)
	_foods.wear_off()
	_foods.wear_off()
	assert_array(seen).is_equal([1, 0])


func test_changing_the_returned_list_changes_nothing() -> void:
	_pouch.add(_ashroot)
	_cooking.eat(_ashroot)
	_foods.active().clear()
	assert_int(_foods.active().size()).is_equal(1)

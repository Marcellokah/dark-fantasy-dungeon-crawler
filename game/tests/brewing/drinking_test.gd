extends GdUnitTestSuite

const RULES: BrewingRules = preload("res://src/brewing/brewing_rules.tres")
const MAX_HEALTH: StatModifier.Stat = StatModifier.Stat.MAX_HEALTH
const DAMAGE: StatModifier.Stat = StatModifier.Stat.DAMAGE
const FRAME_RATES: Array[int] = [7, 30, 60, 144]

var _healing: Plant = RULES.plant(&"bloodmoss")
var _ashroot: Plant = RULES.plant(&"ashroot")
var _bonebloom: Plant = RULES.plant(&"bonebloom")
var _moonberry: Plant = RULES.plant(&"moonberry")
var _sheet: StatSheet
var _health: Health
var _belt: PotionBelt
var _effects: PotionEffects
var _drinking: Drinking


func before_test() -> void:
	_sheet = StatSheet.new({MAX_HEALTH: 100.0, DAMAGE: 100.0})
	_health = Health.new(_sheet)
	_belt = PotionBelt.new(RULES)
	_effects = PotionEffects.new(_sheet, _health)
	_drinking = Drinking.new(_belt, _effects, RULES)


func _advance(seconds: float, rate: int = 60) -> void:
	for i: int in roundi(seconds * rate):
		_drinking.advance(1.0 / rate)


func test_healing_potion_gives_forty_percent_in_one_and_a_half_seconds() -> void:
	for rate: int in [2, 10, 30, 60, 144]:
		before_test()
		_health.hit(70.0)
		_belt.add(_healing)
		assert_bool(_drinking.start()).is_true()
		_advance(1.0, rate)
		assert_int(_health.current).is_equal(30)
		assert_int(_belt.size()).is_equal(0)
		_advance(1.0, rate)
		assert_int(_health.current).is_between(56, 57)
		_advance(0.5, rate)
		assert_int(_health.current).is_equal(70)
		_advance(3.0, rate)
		assert_int(_health.current).is_equal(70)


func test_one_long_step_gives_the_same_as_many_short_ones() -> void:
	_health.hit(70.0)
	_belt.add(_healing)
	_drinking.start()
	_drinking.advance(1.75)
	assert_int(_health.current).is_equal(50)
	assert_float(_effects.time_left(_healing)).is_equal_approx(0.75, 0.0001)


func test_healing_stops_at_the_maximum() -> void:
	_health.hit(20.0)
	# Also in between, not only when the effect ends.
	var highest: Array[int] = [0]
	_health.changed.connect(func() -> void: highest[0] = maxi(highest[0], _health.current))
	_effects.start(_healing)
	for i: int in 14:
		_effects.advance(0.1)
		assert_int(_health.current).is_less_equal(100)
	assert_array(_effects.active()).is_equal([_healing])
	assert_int(_health.current).is_equal(100)
	_effects.advance(0.1)
	assert_int(_health.current).is_equal(100)
	assert_int(highest[0]).is_equal(100)


func test_healing_counts_from_the_raised_maximum() -> void:
	_sheet.add(&"chestplate", [StatModifier.percent(MAX_HEALTH, 0.5)])
	_health.hit(50.0)
	_effects.start(_healing)
	_effects.advance(1.5)
	assert_int(_health.current).is_equal(110)


func test_a_hit_while_healing_only_takes_its_damage() -> void:
	_health.hit(70.0)
	_effects.start(_healing)
	_effects.advance(0.75)
	_health.hit(10.0)
	_effects.advance(0.75)
	assert_int(_health.current).is_equal(60)


func test_healing_ends_with_death() -> void:
	_effects.start(_healing)
	_health.hit(500.0)
	_effects.advance(0.5)
	assert_int(_health.current).is_equal(0)
	assert_array(_effects.active()).is_empty()


func test_a_second_healing_potion_restarts_the_first() -> void:
	_health.hit(90.0)
	_effects.start(_healing)
	_effects.advance(0.75)
	assert_int(_health.current).is_equal(30)
	_effects.start(_healing)
	_effects.advance(1.5)
	assert_int(_health.current).is_equal(70)
	assert_array(_effects.active()).is_empty()


func test_buff_lasts_twenty_seconds() -> void:
	for rate: int in FRAME_RATES:
		before_test()
		_effects.start(_ashroot)
		_advance(19.0, rate)
		assert_float(_sheet.value(DAMAGE)).is_equal_approx(125.0, 0.001)
		assert_float(_effects.time_left(_ashroot)).is_equal_approx(1.0, 0.001)
		_advance(1.0, rate)
		assert_float(_sheet.value(DAMAGE)).is_equal(100.0)
		assert_float(_effects.time_left(_ashroot)).is_equal(0.0)
		assert_array(_effects.active()).is_empty()


func test_the_same_buff_restarts_instead_of_adding_up() -> void:
	_effects.start(_ashroot)
	_effects.advance(15.0)
	_effects.start(_ashroot)
	assert_float(_sheet.value(DAMAGE)).is_equal_approx(125.0, 0.001)
	assert_float(_effects.time_left(_ashroot)).is_equal(20.0)
	assert_int(_effects.active().size()).is_equal(1)
	_effects.advance(19.0)
	assert_float(_sheet.value(DAMAGE)).is_equal_approx(125.0, 0.001)


func test_different_buffs_run_side_by_side() -> void:
	_effects.start(_ashroot)
	_effects.advance(5.0)
	_effects.start(_bonebloom)
	_effects.advance(15.0)
	assert_float(_sheet.value(DAMAGE)).is_equal(100.0)
	assert_float(_sheet.value(StatModifier.Stat.DEFENCE)).is_equal(50.0)
	assert_array(_effects.active()).is_equal([_bonebloom])


func test_food_and_potion_of_one_plant_add_up() -> void:
	var foods: FoodEffects = FoodEffects.new(_sheet, _health, RULES)
	foods.eat(_ashroot)
	_effects.start(_ashroot)
	assert_float(_sheet.value(DAMAGE)).is_equal_approx(135.0, 0.001)
	_effects.advance(20.0)
	assert_float(_sheet.value(DAMAGE)).is_equal_approx(110.0, 0.001)


func test_moonberry_readies_the_skills_at_once() -> void:
	var readied: Array[bool] = []
	_effects.skills_readied.connect(func() -> void: readied.append(true))
	_effects.start(_ashroot)
	assert_array(readied).is_empty()
	_effects.start(_moonberry)
	assert_int(readied.size()).is_equal(1)
	assert_array(_effects.active()).is_equal([_ashroot])


func test_effect_listeners_see_starts_and_ends() -> void:
	var seen: Array[int] = []
	_effects.changed.connect(func() -> void: seen.append(_effects.active().size()))
	_effects.start(_ashroot)
	_effects.advance(10.0)
	_effects.advance(10.0)
	assert_array(seen).is_equal([1, 0])


func test_the_potion_works_only_after_a_full_second() -> void:
	_belt.add(_ashroot)
	_drinking.start()
	_drinking.advance(0.95)
	assert_bool(_drinking.is_drinking()).is_true()
	assert_int(_belt.size()).is_equal(1)
	assert_float(_sheet.value(DAMAGE)).is_equal(100.0)
	_drinking.advance(0.05)
	assert_bool(_drinking.is_drinking()).is_false()
	assert_int(_belt.size()).is_equal(0)
	assert_float(_sheet.value(DAMAGE)).is_equal_approx(125.0, 0.001)
	assert_float(_effects.time_left(_ashroot)).is_equal_approx(20.0, 0.001)


func test_an_interrupted_potion_is_kept_and_does_nothing() -> void:
	_belt.add(_ashroot)
	_drinking.start()
	_drinking.advance(0.9)
	_drinking.interrupt()
	_drinking.advance(5.0)
	assert_bool(_drinking.is_drinking()).is_false()
	assert_int(_belt.count(_ashroot)).is_equal(1)
	assert_array(_effects.active()).is_empty()
	# The next try starts from the beginning.
	assert_bool(_drinking.start()).is_true()
	_drinking.advance(0.5)
	assert_int(_belt.count(_ashroot)).is_equal(1)
	_drinking.advance(0.5)
	assert_int(_belt.count(_ashroot)).is_equal(0)


func test_running_effects_go_on_while_drinking_and_after_an_interruption() -> void:
	_effects.start(_bonebloom)
	_belt.add(_ashroot)
	_drinking.start()
	_drinking.advance(1.5)
	assert_float(_effects.time_left(_bonebloom)).is_equal_approx(18.5, 0.001)
	assert_float(_effects.time_left(_ashroot)).is_equal_approx(19.5, 0.001)


func test_nothing_to_drink() -> void:
	assert_bool(_drinking.start()).is_false()
	assert_bool(_drinking.is_drinking()).is_false()


func test_cannot_start_twice() -> void:
	_belt.add(_ashroot)
	_belt.add(_ashroot)
	_drinking.start()
	_drinking.advance(0.5)
	assert_bool(_drinking.start()).is_false()
	_drinking.advance(0.5)
	assert_int(_belt.size()).is_equal(1)


func test_changing_the_selection_does_not_change_the_potion_being_drunk() -> void:
	_belt.add(_ashroot)
	_belt.add(_bonebloom)
	_drinking.start()
	_belt.select_next()
	_drinking.advance(1.0)
	assert_array(_effects.active()).is_equal([_ashroot])
	assert_int(_belt.count(_bonebloom)).is_equal(1)


func test_signals_tell_how_the_drinking_ended() -> void:
	var seen: Array[Array] = []
	_drinking.started.connect(func(plant: Plant) -> void: seen.append(["started", plant]))
	_drinking.finished.connect(func(plant: Plant) -> void: seen.append(["finished", plant]))
	_drinking.interrupted.connect(func(plant: Plant) -> void: seen.append(["interrupted", plant]))
	_belt.add(_ashroot)
	_drinking.interrupt()
	_drinking.start()
	_drinking.interrupt()
	_drinking.start()
	_drinking.advance(1.0)
	assert_array(seen).is_equal([["started", _ashroot], ["interrupted", _ashroot],
			["started", _ashroot], ["finished", _ashroot]])


func test_an_interruption_during_the_step_still_keeps_the_potion() -> void:
	_health.hit(50.0)
	_effects.start(_healing)
	_belt.add(_ashroot)
	_drinking.start()
	_health.changed.connect(_drinking.interrupt)
	_drinking.advance(1.0)
	assert_int(_belt.count(_ashroot)).is_equal(1)
	assert_array(_effects.active()).is_equal([_healing])

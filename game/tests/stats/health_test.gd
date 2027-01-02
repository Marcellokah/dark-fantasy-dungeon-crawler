extends GdUnitTestSuite

const MAX_HEALTH: StatModifier.Stat = StatModifier.Stat.MAX_HEALTH
const DEFENCE: StatModifier.Stat = StatModifier.Stat.DEFENCE

var _sheet: StatSheet
var _health: Health


func before_test() -> void:
	_sheet = StatSheet.new({MAX_HEALTH: 100.0})
	_health = Health.new(_sheet)


func _assert_health(current: int, maximum: int) -> void:
	assert_int(_health.current).is_equal(current)
	assert_int(_health.maximum()).is_equal(maximum)


func test_starts_full() -> void:
	_assert_health(100, 100)


func test_armour_raises_only_the_maximum() -> void:
	_health.hit(50.0)
	_sheet.add(&"chestplate", [StatModifier.percent(MAX_HEALTH, 0.1)])
	_assert_health(50, 110)
	_sheet.remove(&"chestplate")
	_assert_health(50, 100)


func test_swapping_armour_never_heals() -> void:
	_health.hit(5.0)
	for i: int in 10:
		_sheet.add(&"chestplate", [StatModifier.percent(MAX_HEALTH, 0.1)])
		_sheet.remove(&"chestplate")
	_assert_health(95, 100)


func test_replacing_armour_of_equal_value_loses_no_health() -> void:
	_sheet.add(&"helmet", [StatModifier.percent(MAX_HEALTH, 0.1)])
	_health.add_and_grow(&"food", [StatModifier.percent(MAX_HEALTH, 0.15)])
	_assert_health(115, 125)
	_sheet.add(&"helmet", [StatModifier.percent(MAX_HEALTH, 0.15)])
	_assert_health(115, 130)


func test_food_raises_current_health_too() -> void:
	_health.hit(50.0)
	_health.add_and_grow(&"food", [StatModifier.percent(MAX_HEALTH, 0.15)])
	_assert_health(65, 115)


func test_expired_food_only_cuts_what_is_above_the_maximum() -> void:
	_health.add_and_grow(&"food", [StatModifier.percent(MAX_HEALTH, 0.15)])
	_health.hit(5.0)
	_assert_health(110, 115)
	_sheet.remove(&"food")
	_assert_health(100, 100)


func test_adding_the_same_food_twice_heals_once() -> void:
	_health.hit(50.0)
	for i: int in 2:
		_health.add_and_grow(&"food", [StatModifier.percent(MAX_HEALTH, 0.15)])
	_assert_health(65, 115)


func test_growing_does_not_revive_the_dead() -> void:
	_health.hit(500.0)
	_health.add_and_grow(&"food", [StatModifier.percent(MAX_HEALTH, 0.15)])
	_assert_health(0, 115)


func test_reviving_gives_a_share_of_the_maximum_and_tells_it() -> void:
	var seen: Array[int] = []
	_health.hit(500.0)
	_health.changed.connect(func() -> void: seen.append(_health.current))
	_health.revive(0.29)
	_assert_health(29, 100)
	assert_array(seen).is_equal([29])


func test_reviving_gives_at_least_one_health() -> void:
	_health.hit(500.0)
	_health.revive(0.001)
	_assert_health(1, 100)


func test_reviving_does_nothing_to_the_living() -> void:
	_health.hit(99.0)
	_health.revive(0.4)
	_assert_health(1, 100)


func test_maximum_is_rounded_down_without_float_errors() -> void:
	_sheet = StatSheet.new({MAX_HEALTH: 120.0})
	_health = Health.new(_sheet)
	_sheet.add(&"level", [StatModifier.percent(MAX_HEALTH, 0.095)])
	assert_int(_health.maximum()).is_equal(131)
	# Every whole percentage of 100 must give a whole number, even where floats fall just short.
	_sheet = StatSheet.new({MAX_HEALTH: 100.0})
	_health = Health.new(_sheet)
	for percent: int in 101:
		_sheet.add(&"food", [StatModifier.percent(MAX_HEALTH, percent / 100.0)])
		assert_int(_health.maximum()).is_equal(100 + percent)


func test_hit_is_reduced_by_defence() -> void:
	_sheet.add(&"armour", [StatModifier.flat(DEFENCE, 30.0)])
	assert_int(_health.hit(100.0)).is_equal(77)
	_assert_health(23, 100)


func test_hit_reports_only_the_health_that_was_left() -> void:
	_health.hit(60.0)
	assert_int(_health.hit(60.0)).is_equal(40)
	_assert_health(0, 100)
	assert_int(_health.hit(60.0)).is_equal(0)


func test_negative_damage_does_not_heal() -> void:
	_health.hit(50.0)
	assert_int(_health.hit(-30.0)).is_equal(0)
	_assert_health(50, 100)


func test_large_fractions_are_rounded_down_too() -> void:
	_sheet = StatSheet.new({MAX_HEALTH: 90.0})
	_health = Health.new(_sheet)
	_sheet.add(&"level", [StatModifier.percent(MAX_HEALTH, 0.095)])
	assert_int(_health.maximum()).is_equal(98)


func test_listeners_end_up_with_the_final_health() -> void:
	var seen: Array[int] = []
	_health.changed.connect(func() -> void: seen.append(_health.current))
	_health.hit(50.0)
	assert_int(seen[-1]).is_equal(50)
	_health.add_and_grow(&"food", [StatModifier.percent(MAX_HEALTH, 0.15)])
	assert_int(seen[-1]).is_equal(65)
	_health.hit(5.0)
	_sheet.remove(&"food")
	assert_int(seen[-1]).is_equal(60)
	_health.add_and_grow(&"food", [StatModifier.percent(MAX_HEALTH, 0.5)])
	_sheet.remove(&"food")
	assert_int(seen[-1]).is_equal(100)


func test_refilling_gives_all_health_back_and_tells_it() -> void:
	var seen: Array[int] = []
	_health.hit(70.0)
	_health.changed.connect(func() -> void: seen.append(_health.current))
	_health.refill()
	_assert_health(100, 100)
	assert_array(seen).is_equal([100])


func test_healing_stops_at_the_maximum_and_reports_what_was_gained() -> void:
	_health.hit(50.0)
	assert_int(_health.heal(20)).is_equal(20)
	_assert_health(70, 100)
	assert_int(_health.heal(40)).is_equal(30)
	_assert_health(100, 100)


func test_healing_does_not_revive_the_dead_or_hurt() -> void:
	_health.hit(50.0)
	assert_int(_health.heal(-10)).is_equal(0)
	_assert_health(50, 100)
	_health.hit(500.0)
	assert_int(_health.heal(40)).is_equal(0)
	_assert_health(0, 100)


func test_healing_is_told_only_when_something_was_gained() -> void:
	var seen: Array[int] = []
	_health.hit(50.0)
	_health.changed.connect(func() -> void: seen.append(_health.current))
	_health.heal(0)
	_health.heal(60)
	_health.heal(10)
	assert_array(seen).is_equal([100])

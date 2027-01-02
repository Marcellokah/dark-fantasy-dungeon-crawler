extends GdUnitTestSuite
## Criteria 2-5, 20 and 24 of docs/specs/010-hud.md.

const MAX_HEALTH: StatModifier.Stat = StatModifier.Stat.MAX_HEALTH

var _rules: HudRules
var _sheet: StatSheet
var _health: Health
var _bar: HudHealthBar
var _hurt_count: int


func before_test() -> void:
	_rules = HudRules.new()
	_new_bar(120)


func _new_bar(maximum: int) -> void:
	_sheet = StatSheet.new({MAX_HEALTH: float(maximum)})
	_health = Health.new(_sheet)
	_bar = HudHealthBar.new(_rules, _health)
	_hurt_count = 0
	_bar.hurt.connect(func() -> void: _hurt_count += 1)


func _run(seconds: float) -> void:
	for i: int in roundi(seconds * 60.0):
		_bar.advance(1.0 / 60.0)


## The bar of 120 health is 90 pixels long.
func _pixels(health: int) -> int:
	return roundi(health * 0.75)


func _assert_no_yellow() -> void:
	assert_float(_bar.yellow_opacity()).is_equal(0.0)
	assert_int(_bar.yellow_end()).is_equal(_bar.red_end())


func test_length_follows_the_maximum_up_to_a_limit() -> void:
	var lengths: Array[int] = []
	for maximum: int in [100, 120, 200, 201, 240]:
		_new_bar(maximum)
		lengths.append(_bar.length())
	assert_array(lengths).is_equal([75, 90, 150, 150, 150])


func test_longest_bar_is_still_filled_in_proportion() -> void:
	_new_bar(240)
	assert_int(_bar.red_end()).is_equal(150)
	_health.hit(120.0)
	assert_int(_bar.red_end()).is_equal(75)


func test_fixed_length_does_not_follow_the_maximum() -> void:
	var bar: HudHealthBar = HudHealthBar.new(_rules, _health, 30)
	assert_int(bar.length()).is_equal(30)
	_health.hit(30.0)
	assert_int(bar.red_end()).is_equal(23)
	assert_int(bar.yellow_end()).is_equal(30)


func test_last_health_is_one_pixel_and_none_is_empty() -> void:
	_new_bar(1200)
	_health.hit(1199.0)
	assert_int(_bar.red_end()).is_equal(1)
	_new_bar(120)
	_health.hit(119.0)
	assert_int(_bar.red_end()).is_equal(1)
	_health.hit(1.0)
	assert_int(_bar.red_end()).is_equal(0)


func test_a_hit_leaves_yellow_for_a_while() -> void:
	_assert_no_yellow()
	_health.hit(18.0)
	assert_int(_bar.red_end()).is_equal(_pixels(102))
	assert_int(_bar.yellow_end()).is_equal(90)
	_run(0.6)
	assert_float(_bar.yellow_opacity()).is_equal(1.0)
	assert_int(_bar.yellow_end()).is_equal(90)
	_run(0.25)
	assert_float(_bar.yellow_opacity()).is_equal_approx(0.5, 0.01)
	_run(0.25)
	_assert_no_yellow()
	assert_int(_hurt_count).is_equal(1)


func test_yellow_lasts_exactly_as_long_as_the_rules_say() -> void:
	_health.hit(18.0)
	_bar.advance(0.69)
	assert_float(_bar.yellow_opacity()).is_equal(1.0)
	_bar.advance(0.02)
	assert_float(_bar.yellow_opacity()).is_between(0.9, 0.99)
	_bar.advance(0.28)
	assert_float(_bar.yellow_opacity()).is_between(0.01, 0.1)
	_bar.advance(0.02)
	_assert_no_yellow()


func test_second_hit_restarts_the_wait_and_adds_up() -> void:
	_health.hit(18.0)
	_run(0.5)
	_health.hit(18.0)
	assert_int(_bar.red_end()).is_equal(_pixels(84))
	assert_int(_bar.yellow_end()).is_equal(90)
	_run(0.6)
	assert_float(_bar.yellow_opacity()).is_equal(1.0)
	assert_int(_bar.yellow_end()).is_equal(90)
	_run(0.5)
	_assert_no_yellow()


func test_hit_while_fading_still_adds_up() -> void:
	_health.hit(18.0)
	_run(0.9)
	_health.hit(18.0)
	assert_float(_bar.yellow_opacity()).is_equal(1.0)
	assert_int(_bar.yellow_end()).is_equal(90)


func test_loss_that_disappeared_does_not_come_back() -> void:
	_health.hit(20.0)
	_run(1.1)
	_health.hit(20.0)
	assert_int(_bar.red_end()).is_equal(_pixels(80))
	assert_int(_bar.yellow_end()).is_equal(_pixels(100))


func test_healing_shows_no_yellow() -> void:
	_health.hit(60.0)
	_run(2.0)
	_heal(40)
	assert_int(_bar.red_end()).is_equal(_pixels(100))
	_assert_no_yellow()
	assert_int(_hurt_count).is_equal(1)


func test_healing_grows_over_the_yellow_without_changing_its_time() -> void:
	_health.hit(60.0)
	_run(0.6)
	_heal(40)
	assert_int(_bar.red_end()).is_equal(_pixels(100))
	assert_int(_bar.yellow_end()).is_equal(90)
	_run(0.5)
	_assert_no_yellow()


func test_yellow_covered_by_healing_does_not_come_back() -> void:
	_health.hit(60.0)
	_health.refill()
	_assert_no_yellow()
	_health.hit(8.0)
	assert_int(_bar.yellow_end()).is_equal(90)
	_health.hit(52.0)
	_heal(20)
	assert_int(_bar.red_end()).is_equal(_pixels(80))


func test_expired_food_is_not_a_loss() -> void:
	_new_bar(100)
	_health.add_and_grow(&"food", [StatModifier.percent(MAX_HEALTH, 0.15)])
	_health.hit(5.0)
	_run(2.0)
	_hurt_count = 0
	_sheet.remove(&"food")
	assert_int(_health.current).is_equal(100)
	assert_int(_bar.length()).is_equal(75)
	assert_int(_bar.red_end()).is_equal(75)
	_assert_no_yellow()
	assert_int(_hurt_count).is_equal(0)


func test_shorter_bar_cuts_the_yellow_for_good() -> void:
	_new_bar(100)
	_sheet.add(&"armour", [StatModifier.flat(MAX_HEALTH, 20.0)])
	_health.refill()
	_health.hit(40.0)
	_sheet.remove(&"armour")
	assert_int(_bar.red_end()).is_equal(_pixels(80))
	assert_int(_bar.yellow_end()).is_equal(75)
	_sheet.add(&"armour", [StatModifier.flat(MAX_HEALTH, 20.0)])
	assert_int(_bar.yellow_end()).is_equal(75)


func test_hit_after_a_new_maximum_is_a_loss() -> void:
	_sheet.add(&"armour", [StatModifier.flat(MAX_HEALTH, 20.0)])
	assert_int(_hurt_count).is_equal(0)
	_health.hit(10.0)
	assert_int(_hurt_count).is_equal(1)
	assert_int(_bar.yellow_end()).is_equal(HudRules.filled(120, 140, 105))


## Health can only be refilled for now. Drinking will raise it like this.
func _heal(amount: int) -> void:
	_health.current += amount
	_health.changed.emit()

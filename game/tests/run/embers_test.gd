extends GdUnitTestSuite
## Criteria 17 and 23 of docs/specs/002-progression.md, and the rules of the price list.

const RULES: EmberRules = preload("res://src/run/ember_rules.tres")
const HEALTH: int = 0
const STAMINA: int = 1
const DAMAGE: int = 2
const SKILL_POWER: int = 3

var _sheet: StatSheet
var _health: Health
var _embers: Embers
var _list: Array[StatModifier]


func before_test() -> void:
	_sheet = StatSheet.new({
		StatModifier.Stat.MAX_HEALTH: 100.0, StatModifier.Stat.MAX_STAMINA: 100.0,
		StatModifier.Stat.DAMAGE: 1.0, StatModifier.Stat.SKILL_POWER: 1.0,
	})
	_health = Health.new(_sheet)
	_embers = Embers.new(_sheet, _health, RULES)
	_list = _embers.upgrades()


func test_a_hundred_and_fifty_embers_buy_two_upgrades() -> void:
	_embers.gain(150)
	assert_int(_embers.price()).is_equal(50)
	assert_bool(_embers.buy(_list[DAMAGE])).is_true()
	assert_int(_embers.price()).is_equal(60)
	assert_bool(_embers.buy(_list[STAMINA])).is_true()
	assert_int(_embers.amount).is_equal(40)
	assert_int(_embers.price()).is_equal(70)
	assert_int(_embers.problem(_list[HEALTH])).is_equal(Embers.Problem.TOO_FEW_EMBERS)
	assert_bool(_embers.buy(_list[HEALTH])).is_false()
	assert_int(_embers.amount).is_equal(40)
	assert_int(_embers.steps(_list[HEALTH])).is_equal(0)
	assert_int(_health.maximum()).is_equal(100)


func test_the_exact_price_is_enough() -> void:
	_embers.gain(49)
	assert_bool(_embers.buy(_list[HEALTH])).is_false()
	_embers.gain(1)
	assert_bool(_embers.buy(_list[HEALTH])).is_true()
	assert_int(_embers.amount).is_equal(0)


func test_health_from_embers_also_raises_the_current_health() -> void:
	_embers.gain(1000)
	_health.hit(50.0)
	_embers.buy(_list[HEALTH])
	assert_int(_health.current).is_equal(58)
	assert_int(_health.maximum()).is_equal(108)
	_embers.buy(_list[HEALTH])
	assert_int(_health.current).is_equal(66)
	assert_int(_health.maximum()).is_equal(116)


func test_each_upgrade_gives_what_the_price_list_says() -> void:
	var texts: Array[String] = []
	for upgrade: StatModifier in _list:
		texts.append(GameItem.modifier_text(upgrade))
		_embers.gain(_embers.price())
		_embers.buy(upgrade)
	assert_array(texts).is_equal(["+8% Max Health", "+8% Max Stamina", "+5% Damage", "+8% Skill Power"])
	assert_float(_sheet.value(StatModifier.Stat.MAX_HEALTH)).is_equal_approx(108.0, 0.001)
	assert_float(_sheet.value(StatModifier.Stat.MAX_STAMINA)).is_equal_approx(108.0, 0.001)
	assert_float(_sheet.value(StatModifier.Stat.DAMAGE)).is_equal_approx(1.05, 0.001)
	assert_float(_sheet.value(StatModifier.Stat.SKILL_POWER)).is_equal_approx(1.08, 0.001)


func test_five_steps_of_one_upgrade_are_the_most() -> void:
	_embers.gain(1000)
	for i: int in 5:
		assert_bool(_embers.buy(_list[DAMAGE])).is_true()
	assert_int(_embers.steps(_list[DAMAGE])).is_equal(5)
	assert_float(_sheet.value(StatModifier.Stat.DAMAGE)).is_equal_approx(1.25, 0.001)
	var before: int = _embers.amount
	assert_int(_embers.problem(_list[DAMAGE])).is_equal(Embers.Problem.ALL_STEPS_BOUGHT)
	assert_bool(_embers.buy(_list[DAMAGE])).is_false()
	assert_int(_embers.amount).is_equal(before)
	assert_int(_embers.price()).is_equal(100)
	assert_bool(_embers.buy(_list[HEALTH])).is_true()


func test_listeners_hear_of_gains_and_purchases_only() -> void:
	var seen: Array[int] = []
	_embers.changed.connect(func() -> void: seen.append(_embers.amount))
	_embers.gain(0)
	_embers.gain(-5)
	_embers.buy(_list[HEALTH])
	_embers.gain(60)
	_embers.buy(_list[HEALTH])
	assert_array(seen).is_equal([60, 10])


func test_clearing_takes_the_embers_and_every_upgrade() -> void:
	_embers.gain(1000)
	for upgrade: StatModifier in _list:
		_embers.buy(upgrade)
	_embers.clear()
	assert_int(_embers.amount).is_equal(0)
	assert_int(_embers.price()).is_equal(50)
	assert_int(_health.maximum()).is_equal(100)
	assert_int(_health.current).is_equal(100)
	assert_float(_sheet.value(StatModifier.Stat.MAX_STAMINA)).is_equal(100.0)
	assert_float(_sheet.value(StatModifier.Stat.DAMAGE)).is_equal(1.0)
	assert_float(_sheet.value(StatModifier.Stat.SKILL_POWER)).is_equal(1.0)

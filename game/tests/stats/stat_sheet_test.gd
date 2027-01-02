extends GdUnitTestSuite

const HEALTH: StatModifier.Stat = StatModifier.Stat.MAX_HEALTH
const DEFENCE: StatModifier.Stat = StatModifier.Stat.DEFENCE
const DAMAGE: StatModifier.Stat = StatModifier.Stat.DAMAGE
const COOLDOWN: StatModifier.Stat = StatModifier.Stat.COOLDOWN


func _sheet() -> StatSheet:
	return StatSheet.new({HEALTH: 100.0, DAMAGE: 20.0})


func test_percentages_on_the_same_stat_add_up() -> void:
	var sheet: StatSheet = _sheet()
	sheet.add(&"food", [StatModifier.percent(DAMAGE, 0.2)])
	sheet.add(&"potion", [StatModifier.percent(DAMAGE, 0.3)])
	assert_float(sheet.value(DAMAGE)).is_equal_approx(30.0, 0.0001)


func test_flat_bonuses_count_before_percentages() -> void:
	var sheet: StatSheet = _sheet()
	sheet.add(&"rune", [StatModifier.percent(DAMAGE, 0.5), StatModifier.flat(DAMAGE, 10.0)])
	assert_float(sheet.value(DAMAGE)).is_equal_approx(45.0, 0.0001)


func test_modifiers_only_touch_their_own_stat() -> void:
	var sheet: StatSheet = _sheet()
	sheet.add(&"helmet", [StatModifier.flat(DEFENCE, 6.0)])
	assert_float(sheet.value(DEFENCE)).is_equal(6.0)
	assert_float(sheet.value(DAMAGE)).is_equal(20.0)


func test_removing_sources_restores_every_value_exactly() -> void:
	var sheet: StatSheet = _sheet()
	sheet.add(&"level", [StatModifier.percent(HEALTH, 0.095)])
	var before: Array[float] = _all_values(sheet)
	for i: int in 20:
		sheet.add(StringName("item%d" % i), [StatModifier.percent(HEALTH, 0.1), StatModifier.percent(DAMAGE, 0.08), StatModifier.flat(DEFENCE, 0.3), StatModifier.percent(COOLDOWN, -0.1)])
	assert_array(_all_values(sheet)).is_not_equal(before)
	for i: int in 20:
		sheet.remove(StringName("item%d" % i))
	assert_array(_all_values(sheet)).is_equal(before)


func test_equal_modifiers_from_two_sources_are_removed_separately() -> void:
	var sheet: StatSheet = _sheet()
	sheet.add(&"helmet", [StatModifier.flat(DEFENCE, 6.0)])
	sheet.add(&"boots", [StatModifier.flat(DEFENCE, 6.0)])
	sheet.remove(&"helmet")
	sheet.remove(&"helmet")
	assert_float(sheet.value(DEFENCE)).is_equal(6.0)


func test_adding_a_source_again_replaces_it() -> void:
	var sheet: StatSheet = _sheet()
	sheet.add(&"helmet", [StatModifier.flat(DEFENCE, 6.0)])
	sheet.add(&"helmet", [StatModifier.flat(DEFENCE, 9.0)])
	assert_float(sheet.value(DEFENCE)).is_equal(9.0)


func test_changing_the_passed_list_later_does_not_change_the_sheet() -> void:
	var sheet: StatSheet = _sheet()
	var modifiers: Array[StatModifier] = [StatModifier.flat(DEFENCE, 6.0)]
	sheet.add(&"helmet", modifiers)
	modifiers.clear()
	assert_float(sheet.value(DEFENCE)).is_equal(6.0)


func test_values_never_go_below_zero() -> void:
	var sheet: StatSheet = _sheet()
	sheet.add(&"curse", [StatModifier.percent(DAMAGE, -1.5)])
	assert_float(sheet.value(DAMAGE)).is_equal(0.0)


func test_cooldown_without_modifiers_is_unchanged() -> void:
	assert_float(_sheet().cooldown(10.0)).is_equal(10.0)


func test_cooldown_reductions_add_up_below_the_cap() -> void:
	var sheet: StatSheet = _sheet()
	for i: int in 3:
		sheet.add(StringName("armour%d" % i), [StatModifier.percent(COOLDOWN, -0.1)])
	assert_float(sheet.cooldown(10.0)).is_equal_approx(7.0, 0.0001)


func test_four_armours_and_a_food_stop_at_forty_percent() -> void:
	var sheet: StatSheet = _sheet()
	for i: int in 4:
		sheet.add(StringName("armour%d" % i), [StatModifier.percent(COOLDOWN, -0.1)])
	sheet.add(&"food", [StatModifier.percent(COOLDOWN, -0.1)])
	assert_float(sheet.cooldown(10.0)).is_equal_approx(6.0, 0.0001)
	sheet.remove(&"food")
	sheet.remove(&"armour0")
	assert_float(sheet.cooldown(10.0)).is_equal_approx(7.0, 0.0001)


func test_the_cooldown_cap_can_be_tuned() -> void:
	var rules: StatRules = StatRules.new()
	rules.max_cooldown_reduction = 0.25
	var sheet: StatSheet = StatSheet.new({}, rules)
	sheet.add(&"food", [StatModifier.percent(COOLDOWN, -0.5)])
	assert_float(sheet.cooldown(10.0)).is_equal_approx(7.5, 0.0001)


func _all_values(sheet: StatSheet) -> Array[float]:
	var values: Array[float] = [sheet.cooldown(10.0)]
	for stat: StatModifier.Stat in StatModifier.Stat.values():
		values.append(sheet.value(stat))
	return values


func test_two_large_penalties_do_not_turn_into_a_bonus() -> void:
	var sheet: StatSheet = _sheet()
	sheet.add(&"curse", [StatModifier.flat(DAMAGE, -30.0), StatModifier.percent(DAMAGE, -1.5)])
	assert_float(sheet.value(DAMAGE)).is_equal(0.0)


func test_editing_a_modifier_later_does_not_change_the_sheet() -> void:
	var sheet: StatSheet = _sheet()
	var modifier: StatModifier = StatModifier.flat(DEFENCE, 6.0)
	sheet.add(&"helmet", [modifier])
	modifier.amount = 0.0
	assert_float(sheet.value(DEFENCE)).is_equal(6.0)


func test_a_flat_penalty_above_the_base_value_stops_at_zero() -> void:
	var sheet: StatSheet = _sheet()
	sheet.add(&"curse", [StatModifier.flat(DAMAGE, -30.0)])
	assert_float(sheet.value(DAMAGE)).is_equal(0.0)


func test_changing_the_base_values_later_does_not_change_the_sheet() -> void:
	var base: Dictionary[StatModifier.Stat, float] = {DAMAGE: 20.0}
	var sheet: StatSheet = StatSheet.new(base)
	base[DAMAGE] = 50.0
	assert_float(sheet.value(DAMAGE)).is_equal(20.0)

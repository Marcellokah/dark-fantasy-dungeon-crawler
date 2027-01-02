extends GdUnitTestSuite
## Criteria 6 and 7 of docs/specs/002-progression.md, weapon prices and the saved form.

const RULES: WeaponRules = preload("res://src/weapons/weapon_rules.tres")
const Problem := WeaponCollection.Problem
## The "Angol nevek" table, as ids. They must match the ids of the character data (#10).
const WEAPONS: Dictionary[StringName, Array] = {
	&"assassin": [&"twin_daggers", &"hooked_chain", &"curved_blade"],
	&"paladin": [&"sword_and_shield", &"mace", &"greathammer"],
	&"mage": [&"staff", &"spellbook", &"bladed_staff"],
	&"ranger": [&"longbow", &"crossbow", &"spear"],
}

var _weapons: WeaponCollection
var _changes: int


func before_test() -> void:
	_weapons = WeaponCollection.new(RULES)
	_changes = 0
	_weapons.changed.connect(func() -> void: _changes += 1)


func _damage(weapon: StringName, base: float) -> float:
	var sheet: StatSheet = StatSheet.new({StatModifier.Stat.DAMAGE: base})
	sheet.add(WeaponCollection.DAMAGE_SOURCE, _weapons.damage_modifiers(weapon))
	return sheet.value(StatModifier.Stat.DAMAGE)


func _saved(essence: Variant, levels: Variant) -> WeaponCollection:
	return WeaponCollection.from_dict({"essence": essence, "levels": levels}, RULES)


func test_every_character_has_three_weapons_in_order() -> void:
	assert_array(RULES.weapons.keys()).is_equal(WEAPONS.keys())
	for character: StringName in WEAPONS:
		assert_array(RULES.weapons[character]).is_equal(WEAPONS[character])


func test_only_the_first_weapon_is_unlocked_at_the_start() -> void:
	assert_int(_weapons.essence).is_equal(0)
	for character: StringName in WEAPONS:
		var levels: Array = WEAPONS[character].map(func(id: StringName) -> int: return _weapons.level(id))
		assert_array(levels).is_equal([1, 0, 0])
		assert_bool(_weapons.is_unlocked(WEAPONS[character][0])).is_true()
		assert_bool(_weapons.is_unlocked(WEAPONS[character][1])).is_false()


func test_unlocking_the_second_weapon_takes_six_of_seven() -> void:
	_weapons.gain_essence(7)
	_changes = 0
	assert_bool(_weapons.unlock(&"mace")).is_true()
	assert_int(_weapons.essence).is_equal(1)
	assert_int(_weapons.level(&"mace")).is_equal(1)
	assert_int(_changes).is_equal(1)


func test_five_essence_is_not_enough_and_is_kept() -> void:
	_weapons.gain_essence(5)
	_changes = 0
	assert_int(_weapons.unlock_problem(&"mace")).is_equal(Problem.NOT_ENOUGH_ESSENCE)
	assert_bool(_weapons.unlock(&"mace")).is_false()
	assert_int(_weapons.essence).is_equal(5)
	assert_int(_weapons.level(&"mace")).is_equal(0)
	assert_int(_changes).is_equal(0)


func test_exact_price_is_enough() -> void:
	_weapons.gain_essence(6)
	assert_int(_weapons.unlock_problem(&"mace")).is_equal(Problem.NONE)
	assert_bool(_weapons.unlock(&"mace")).is_true()
	assert_int(_weapons.essence).is_equal(0)


func test_third_weapon_can_come_first_for_ten() -> void:
	_weapons.gain_essence(9)
	assert_bool(_weapons.unlock(&"greathammer")).is_false()
	_weapons.gain_essence(1)
	assert_bool(_weapons.unlock(&"greathammer")).is_true()
	assert_int(_weapons.essence).is_equal(0)
	assert_bool(_weapons.is_unlocked(&"mace")).is_false()


func test_essence_is_shared_by_the_characters() -> void:
	_weapons.gain_essence(12)
	assert_bool(_weapons.unlock(&"mace")).is_true()
	assert_bool(_weapons.unlock(&"crossbow")).is_true()
	assert_int(_weapons.essence).is_equal(0)


func test_an_unlocked_weapon_cannot_be_unlocked_again() -> void:
	_weapons.gain_essence(50)
	for weapon: StringName in [&"staff", &"spellbook"]:
		_weapons.unlock(weapon)
		var before: int = _weapons.essence
		assert_int(_weapons.unlock_problem(weapon)).is_equal(Problem.ALREADY_UNLOCKED)
		assert_bool(_weapons.unlock(weapon)).is_false()
		assert_int(_weapons.essence).is_equal(before)


func test_levels_cost_three_five_seven_nine() -> void:
	_weapons.gain_essence(100)
	for cost: int in [3, 5, 7, 9]:
		var before: int = _weapons.essence
		var level: int = _weapons.level(&"staff")
		_changes = 0
		assert_int(_weapons.next_cost(&"staff")).is_equal(cost)
		assert_bool(_weapons.upgrade(&"staff")).is_true()
		assert_int(before - _weapons.essence).is_equal(cost)
		assert_int(_weapons.level(&"staff")).is_equal(level + 1)
		assert_int(_changes).is_equal(1)
	assert_int(_weapons.level(&"staff")).is_equal(5)


func test_level_five_is_the_last() -> void:
	_weapons = _saved(100, {"staff": 5})
	assert_int(_weapons.next_cost(&"staff")).is_equal(0)
	assert_int(_weapons.upgrade_problem(&"staff")).is_equal(Problem.MAX_LEVEL)
	assert_bool(_weapons.upgrade(&"staff")).is_false()
	assert_int(_weapons.level(&"staff")).is_equal(5)
	assert_int(_weapons.essence).is_equal(100)


func test_upgrade_needs_the_exact_price() -> void:
	_weapons.gain_essence(2)
	_changes = 0
	assert_int(_weapons.upgrade_problem(&"staff")).is_equal(Problem.NOT_ENOUGH_ESSENCE)
	assert_bool(_weapons.upgrade(&"staff")).is_false()
	assert_int(_weapons.essence).is_equal(2)
	assert_int(_weapons.level(&"staff")).is_equal(1)
	assert_int(_changes).is_equal(0)
	_weapons.gain_essence(1)
	assert_int(_weapons.upgrade_problem(&"staff")).is_equal(Problem.NONE)
	assert_bool(_weapons.upgrade(&"staff")).is_true()


func test_a_locked_weapon_cannot_be_upgraded() -> void:
	_weapons.gain_essence(50)
	assert_int(_weapons.upgrade_problem(&"mace")).is_equal(Problem.LOCKED)
	assert_bool(_weapons.upgrade(&"mace")).is_false()
	assert_int(_weapons.essence).is_equal(50)
	assert_int(_weapons.level(&"mace")).is_equal(0)


func test_next_cost_of_a_locked_weapon_is_its_unlock_price() -> void:
	for character: StringName in WEAPONS:
		assert_int(_weapons.next_cost(WEAPONS[character][1])).is_equal(6)
		assert_int(_weapons.next_cost(WEAPONS[character][2])).is_equal(10)


func test_every_weapon_of_a_character_costs_88() -> void:
	_weapons.gain_essence(88)
	for weapon: StringName in WEAPONS[&"ranger"]:
		_weapons.unlock(weapon)
		for step: int in 4:
			_weapons.upgrade(weapon)
		assert_int(_weapons.level(weapon)).is_equal(5)
	assert_int(_weapons.essence).is_equal(0)


func test_an_unknown_weapon_cannot_be_bought() -> void:
	_weapons.gain_essence(50)
	assert_int(_weapons.unlock_problem(&"banjo")).is_equal(Problem.UNKNOWN_WEAPON)
	assert_int(_weapons.upgrade_problem(&"banjo")).is_equal(Problem.UNKNOWN_WEAPON)
	assert_bool(_weapons.unlock(&"banjo")).is_false()
	assert_bool(_weapons.upgrade(&"banjo")).is_false()
	assert_int(_weapons.level(&"banjo")).is_equal(0)
	assert_int(_weapons.next_cost(&"banjo")).is_equal(0)
	assert_int(_weapons.essence).is_equal(50)


func test_each_level_adds_two_percent_damage() -> void:
	for level: int in range(1, 6):
		_weapons = _saved(0, {"mace": level})
		assert_float(_damage(&"mace", 50.0)).is_equal_approx(50.0 + (level - 1), 0.0001)


func test_level_five_deals_108_percent() -> void:
	var first: float = _damage(&"staff", 40.0)
	_weapons = _saved(0, {"staff": 5})
	assert_float(_damage(&"staff", 40.0) / first).is_equal_approx(1.08, 0.0001)


func test_a_locked_weapon_changes_no_damage() -> void:
	assert_float(_damage(&"mace", 50.0)).is_equal(50.0)


func test_essence_gain_ignores_nothing_and_negatives() -> void:
	_weapons.gain_essence(4)
	assert_int(_changes).is_equal(1)
	_weapons.gain_essence(0)
	_weapons.gain_essence(-3)
	assert_int(_weapons.essence).is_equal(4)
	assert_int(_changes).is_equal(1)


func test_a_huge_gain_still_saves_and_loads() -> void:
	_weapons.gain_essence(1)
	_weapons.gain_essence(9223372036854775807)
	assert_int(_weapons.essence).is_greater(1)
	var loaded: WeaponCollection = WeaponCollection.from_dict(JSON.parse_string(JSON.stringify(_weapons.to_dict())), RULES)
	assert_object(loaded).is_not_null()


func test_saved_state_survives_json() -> void:
	_weapons.gain_essence(20)
	_weapons.unlock(&"curved_blade")
	_weapons.upgrade(&"curved_blade")
	var loaded: WeaponCollection = WeaponCollection.from_dict(JSON.parse_string(JSON.stringify(_weapons.to_dict())), RULES)
	assert_int(loaded.essence).is_equal(7)
	assert_int(loaded.level(&"curved_blade")).is_equal(2)
	assert_int(loaded.level(&"twin_daggers")).is_equal(1)
	assert_int(loaded.level(&"hooked_chain")).is_equal(0)
	assert_dict(loaded.to_dict()).is_equal(_weapons.to_dict())


func test_saved_form_is_a_copy() -> void:
	_weapons.to_dict()["levels"][&"staff"] = 5
	assert_int(_weapons.level(&"staff")).is_equal(1)


func test_first_weapons_stay_unlocked_when_the_save_lacks_them() -> void:
	assert_int(_saved(3, {}).level(&"staff")).is_equal(1)


func test_damaged_saves_are_refused() -> void:
	for essence: Variant in [null, -1, -1.0, 1.5, "7", true, NAN, INF, 1.0e17, 1.0e300, 9223372036854775807]:
		assert_object(_saved(essence, {})).override_failure_message("essence %s" % [essence]).is_null()
	for levels: Variant in [null, [], "x", {"banjo": 1}, {3: 1}, {"mace": 0}, {"mace": 6}, {"mace": -1}, {"mace": 1.5}, {"mace": "2"}, {"mace": null}]:
		assert_object(_saved(7, levels)).override_failure_message("levels %s" % [levels]).is_null()
	assert_object(WeaponCollection.from_dict({}, RULES)).is_null()

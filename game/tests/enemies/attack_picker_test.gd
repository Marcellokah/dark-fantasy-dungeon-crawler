extends GdUnitTestSuite
## Criterion 13 of docs/specs/005-combat.md.

const RULES: EnemyRules = preload("res://src/enemies/skeleton_swordsman/skeleton_swordsman.tres")


func test_ratios_and_repeats_of_a_thousand_attacks(
		random_seed: int, test_parameters: Array = [[1], [2], [3]]) -> void:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = random_seed
	var picker: AttackPicker = AttackPicker.new(RULES, random)
	var counts: Dictionary[StringName, int] = {&"quick": 0, &"double": 0, &"heavy": 0}
	var picks: Array[StringName] = []
	var twice: bool = false
	for i: int in 1000:
		var id: StringName = picker.pick().id
		picks.append(id)
		counts[id] += 1
		if i >= 1 and picks[i - 1] == id:
			twice = true
		if i >= 2:
			assert_bool(picks[i - 1] == id and picks[i - 2] == id).is_false()
	assert_bool(twice).is_true()
	assert_float(counts[&"quick"] / 10.0).is_equal_approx(41.0, 5.0)
	assert_float(counts[&"double"] / 10.0).is_equal_approx(31.0, 5.0)
	assert_float(counts[&"heavy"] / 10.0).is_equal_approx(27.0, 5.0)


func test_a_single_attack_may_repeat() -> void:
	var rules: EnemyRules = RULES.duplicate()
	rules.attacks = [RULES.attacks[0]]
	var picker: AttackPicker = AttackPicker.new(rules, RandomNumberGenerator.new())
	for i: int in 5:
		assert_object(picker.pick()).is_same(RULES.attacks[0])


func test_the_only_attack_with_a_chance_may_repeat() -> void:
	var rules: EnemyRules = RULES.duplicate()
	var never: EnemyAttack = RULES.attacks[0].duplicate()
	never.weight = 0.0
	var never_either: EnemyAttack = RULES.attacks[1].duplicate()
	never_either.weight = 0.0
	rules.attacks = [never, RULES.attacks[2], never_either]
	var picker: AttackPicker = AttackPicker.new(rules, RandomNumberGenerator.new())
	for i: int in 5:
		assert_object(picker.pick()).is_same(RULES.attacks[2])

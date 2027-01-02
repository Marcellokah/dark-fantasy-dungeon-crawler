extends GdUnitTestSuite
## Criteria 2-5 of docs/specs/002-progression.md, skill variants and the saved form.

const RULES: ProgressionRules = preload("res://src/progression/progression_rules.tres")
const ROSTER: CharacterRoster = preload("res://src/progression/character_roster.tres")
const ALL_XP: int = 12350

var _progress: CharacterProgress
var _changes: int


func before_test() -> void:
	_progress = CharacterProgress.new(RULES)
	_changes = 0
	_progress.changed.connect(func() -> void: _changes += 1)


func _reach(level: int) -> void:
	_progress.gain_xp(RULES.xp_for_level(level) - _progress.total_xp)


func _maximum_health(id: StringName) -> int:
	var sheet: StatSheet = StatSheet.new(ROSTER.find(id).base_stats())
	sheet.add(CharacterProgress.LEVEL_SOURCE, _progress.level_modifiers())
	return Health.new(sheet).maximum()


func test_a_new_character() -> void:
	assert_int(_progress.level()).is_equal(1)
	assert_int(_progress.free_points()).is_equal(0)
	assert_int(_progress.xp_to_next_level()).is_equal(200)
	assert_bool(_progress.is_unlocked(0)).is_true()
	assert_bool(_progress.is_unlocked(1)).is_false()
	assert_bool(_progress.is_unlocked(-1)).is_false()
	assert_int(_maximum_health(&"paladin")).is_equal(120)


func test_450_xp_gives_level_three() -> void:
	assert_int(_progress.gain_xp(450)).is_equal(2)
	assert_int(_progress.level()).is_equal(3)
	assert_int(_progress.free_points()).is_equal(2)
	assert_int(_progress.xp_in_level()).is_equal(0)
	assert_int(_progress.xp_to_next_level()).is_equal(300)


func test_one_xp_short_of_a_level() -> void:
	assert_int(_progress.gain_xp(199)).is_equal(0)
	assert_int(_progress.level()).is_equal(1)
	assert_int(_progress.xp_in_level()).is_equal(199)
	assert_int(_progress.gain_xp(1)).is_equal(1)
	assert_int(_progress.xp_in_level()).is_equal(0)


func test_xp_stops_at_level_twenty() -> void:
	_progress.gain_xp(ALL_XP - 1)
	assert_int(_progress.level()).is_equal(19)
	assert_int(_progress.xp_in_level()).is_equal(1099)
	_progress.gain_xp(1)
	assert_int(_progress.level()).is_equal(20)
	_changes = 0
	assert_int(_progress.gain_xp(5000)).is_equal(0)
	assert_int(_progress.level()).is_equal(20)
	assert_int(_progress.earned_points()).is_equal(19)
	assert_int(_progress.total_xp).is_equal(ALL_XP)
	assert_int(_progress.xp_in_level()).is_equal(0)
	assert_int(_progress.xp_to_next_level()).is_equal(0)
	assert_int(_changes).is_equal(0)


func test_a_huge_gain_stops_at_level_twenty_too() -> void:
	_progress.gain_xp(100)
	assert_int(_progress.gain_xp(9223372036854775807)).is_equal(19)
	assert_int(_progress.total_xp).is_equal(ALL_XP)


func test_xp_is_never_taken_away() -> void:
	_progress.gain_xp(300)
	assert_int(_progress.gain_xp(-200)).is_equal(0)
	assert_int(_progress.total_xp).is_equal(300)


func test_skills_are_unlocked_in_order() -> void:
	_reach(6)
	assert_int(_progress.free_points()).is_equal(5)
	assert_bool(_progress.can_unlock(2)).is_false()
	assert_bool(_progress.unlock(2)).is_false()
	assert_int(_progress.free_points()).is_equal(5)
	assert_bool(_progress.unlock(1)).is_true()
	assert_int(_progress.free_points()).is_equal(3)
	assert_bool(_progress.can_unlock(2)).is_true()
	assert_bool(_progress.unlock(2)).is_true()
	assert_int(_progress.free_points()).is_equal(0)
	assert_int(_progress.unlocked_skills).is_equal(3)


func test_skills_need_enough_points_and_are_bought_once() -> void:
	_reach(2)
	assert_bool(_progress.unlock(1)).is_false()
	_reach(20)
	assert_bool(_progress.unlock(0)).is_false()
	for skill: int in [1, 2, 3]:
		assert_bool(_progress.unlock(skill)).is_true()
		assert_bool(_progress.unlock(skill)).is_false()
	assert_int(_progress.free_points()).is_equal(10)
	assert_bool(_progress.unlock(4)).is_false()
	assert_bool(_progress.unlock(-1)).is_false()


func test_variant_prices_use_up_exactly_all_points() -> void:
	_reach(20)
	for skill: int in [1, 2, 3]:
		_progress.unlock(skill)
	var left: Array[int] = []
	for skill: int in 4:
		assert_bool(_progress.buy_variant(skill)).is_true()
		left.append(_progress.free_points())
	assert_array(left).is_equal([8, 6, 3, 0])


func test_variant_needs_its_skill_and_the_points() -> void:
	_reach(2)
	assert_bool(_progress.buy_variant(0)).is_false()
	_reach(20)
	assert_bool(_progress.buy_variant(1)).is_false()
	assert_bool(_progress.buy_variant(-1)).is_false()
	assert_bool(_progress.buy_variant(4)).is_false()
	assert_int(_progress.free_points()).is_equal(19)
	assert_bool(_progress.buy_variant(0)).is_true()
	assert_bool(_progress.buy_variant(0)).is_false()
	assert_int(_progress.free_points()).is_equal(17)


func test_variant_can_be_switched_freely_once_owned() -> void:
	_reach(3)
	assert_bool(_progress.use_variant(0, true)).is_false()
	assert_bool(_progress.uses_variant(0)).is_false()
	_progress.buy_variant(0)
	assert_bool(_progress.has_variant(0)).is_true()
	assert_bool(_progress.uses_variant(0)).is_false()
	assert_bool(_progress.use_variant(0, true)).is_true()
	assert_bool(_progress.uses_variant(0)).is_true()
	assert_bool(_progress.use_variant(0, false)).is_true()
	assert_bool(_progress.uses_variant(0)).is_false()
	assert_int(_progress.free_points()).is_equal(0)


func test_every_real_change_is_told_once() -> void:
	_reach(6)
	_progress.unlock(2)
	_progress.unlock(1)
	_progress.buy_variant(1)
	_progress.buy_variant(1)
	_progress.use_variant(1, true)
	_progress.use_variant(1, true)
	assert_int(_changes).is_equal(4)


func test_health_at_level_twenty() -> void:
	_reach(20)
	assert_int(_maximum_health(&"paladin")).is_equal(131)
	assert_int(_maximum_health(&"assassin")).is_equal(87)


func test_progress_survives_json() -> void:
	_progress.gain_xp(4321)
	_progress.unlock(1)
	_progress.buy_variant(0)
	_progress.buy_variant(1)
	_progress.use_variant(1, true)
	var data: Dictionary = JSON.parse_string(JSON.stringify(_progress.to_dict()))
	var loaded: CharacterProgress = CharacterProgress.from_dict(data, RULES)
	assert_dict(loaded.to_dict()).is_equal(_progress.to_dict())
	assert_int(loaded.total_xp).is_equal(4321)
	assert_int(loaded.unlocked_skills).is_equal(2)
	assert_int(loaded.free_points()).is_equal(_progress.free_points())
	assert_bool(loaded.has_variant(0)).is_true()
	assert_bool(loaded.uses_variant(0)).is_false()
	assert_bool(loaded.uses_variant(1)).is_true()


func test_saved_form_is_a_copy() -> void:
	_reach(3)
	_progress.to_dict()["owned_variants"][0] = true
	assert_bool(_progress.has_variant(0)).is_false()


func test_saved_xp_above_the_last_level_is_cut() -> void:
	var loaded: CharacterProgress = CharacterProgress.from_dict(_saved({"xp": 99999.0}), RULES)
	assert_int(loaded.total_xp).is_equal(ALL_XP)


@warning_ignore("unused_parameter")
func test_damaged_data_is_refused(change: Dictionary, test_parameters: Array = [
	[{"xp": -1}],
	[{"xp": 10.5}],
	[{"xp": NAN}],
	[{"xp": INF}],
	[{"xp": 1e300}],
	# Just above the largest number JSON keeps exact.
	[{"xp": 9007199254740994.0}],
	[{"xp": "450"}],
	[{"xp": null}],
	[{"unlocked_skills": 0}],
	[{"unlocked_skills": 5, "xp": 12350}],
	[{"unlocked_skills": true}],
	# One point short of the second skill.
	[{"unlocked_skills": 2, "xp": 449}],
	[{"owned_variants": null}],
	[{"owned_variants": [false, false, false]}],
	[{"owned_variants": [0, 0, 0, 0]}],
	[{"active_variants": "none"}],
	# A variant of a locked skill.
	[{"owned_variants": [false, true, false, false], "xp": 12350}],
	# A variant in use that was never bought.
	[{"active_variants": [true, false, false, false], "xp": 12350}],
	# A variant without the points for it.
	[{"owned_variants": [true, false, false, false], "xp": 449}],
]) -> void:
	assert_object(CharacterProgress.from_dict(_saved(change), RULES)).is_null()


func test_overspent_points_can_be_refunded() -> void:
	# 449 XP is level 2: one point, but the second skill costs two.
	var loaded: CharacterProgress = CharacterProgress.from_dict(_saved({"unlocked_skills": 2, "xp": 449}), RULES, true)
	assert_int(loaded.total_xp).is_equal(449)
	assert_int(loaded.unlocked_skills).is_equal(1)
	assert_int(loaded.free_points()).is_equal(1)
	var owned: Array = [true, false, false, false]
	loaded = CharacterProgress.from_dict(_saved({"xp": 449, "owned_variants": owned, "active_variants": owned}), RULES, true)
	assert_bool(loaded.has_variant(0)).is_false()
	assert_bool(loaded.uses_variant(0)).is_false()
	assert_int(loaded.free_points()).is_equal(1)


func test_refund_leaves_payable_and_damaged_data_alone() -> void:
	# 450 XP is level 3: exactly the two points of the second skill.
	var loaded: CharacterProgress = CharacterProgress.from_dict(_saved({"unlocked_skills": 2, "xp": 450}), RULES, true)
	assert_int(loaded.unlocked_skills).is_equal(2)
	assert_int(loaded.free_points()).is_equal(0)
	assert_object(CharacterProgress.from_dict(_saved({"unlocked_skills": 5, "xp": 12350}), RULES, true)).is_null()


func test_the_unchanged_sample_is_accepted() -> void:
	assert_object(CharacterProgress.from_dict(_saved({}), RULES)).is_not_null()
	assert_object(CharacterProgress.from_dict({}, RULES)).is_null()


func _saved(change: Dictionary) -> Dictionary:
	var data: Dictionary = {
		"xp": 0.0, "unlocked_skills": 1.0,
		"owned_variants": [false, false, false, false], "active_variants": [false, false, false, false],
	}
	data.merge(change, true)
	return data

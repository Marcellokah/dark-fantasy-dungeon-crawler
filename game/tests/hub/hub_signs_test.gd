extends GdUnitTestSuite
## Criteria 8 and 9 of docs/specs/011-hub.md: when the forge glows and the altar burns.

const LEVEL: String = "res://scenes/main.tscn"

var _progress: LastingProgress
var _weapons: WeaponCollection
var _paladin: CharacterData = LastingProgress.ROSTER.find(&"paladin")
var _assassin: CharacterData = LastingProgress.ROSTER.find(&"assassin")


func before_test() -> void:
	_progress = LastingProgress.new(LEVEL)
	_weapons = _progress.weapons


func _forge() -> bool:
	return HubSigns.forge_glows(_progress, _paladin)


func _altar() -> bool:
	return HubSigns.altar_burns(_progress, _paladin)


func _points(count: int) -> void:
	var paladin: CharacterProgress = _progress.character(&"paladin")
	paladin.gain_xp(LastingProgress.PROGRESSION_RULES.xp_for_level(count + 1) - paladin.total_xp)


func test_both_are_dark_at_the_first_start() -> void:
	assert_bool(_forge()).is_false()
	assert_bool(_altar()).is_false()


func test_the_forge_glows_from_six_essence_until_the_second_weapon_is_bought() -> void:
	_weapons.gain_essence(3 + 5 + 7 + 5)
	for step: int in 3:
		_weapons.upgrade(&"sword_and_shield")
	assert_int(_weapons.level(&"sword_and_shield")).is_equal(4)
	assert_int(_weapons.essence).is_equal(5)
	assert_bool(_forge()).is_false()
	_weapons.gain_essence(1)
	assert_bool(_forge()).is_true()
	assert_bool(_weapons.unlock(&"mace")).is_true()
	assert_bool(_forge()).is_false()


func test_the_forge_glows_for_an_upgrade() -> void:
	_weapons.gain_essence(2)
	assert_bool(_forge()).is_false()
	_weapons.gain_essence(1)
	assert_bool(_forge()).is_true()


func test_the_forge_glows_for_a_weapon_that_is_not_the_first() -> void:
	_weapons.gain_essence(3 + 5 + 7 + 9 + 6 + 3)
	for step: int in 4:
		_weapons.upgrade(&"sword_and_shield")
	_weapons.unlock(&"mace")
	assert_int(_weapons.essence).is_equal(3)
	assert_bool(_forge()).is_true()


func test_the_forge_only_looks_at_the_weapons_of_the_hero() -> void:
	_weapons.gain_essence(3 + 5 + 7 + 5)
	for step: int in 3:
		_weapons.upgrade(&"sword_and_shield")
	assert_bool(HubSigns.forge_glows(_progress, _assassin)).is_true()
	assert_bool(_forge()).is_false()


func test_the_forge_is_dark_when_everything_is_bought() -> void:
	_weapons.gain_essence(1000)
	for weapon: NamedEntry in _paladin.weapons:
		_weapons.unlock(weapon.id)
		for step: int in 4:
			assert_bool(_forge()).is_true()
			_weapons.upgrade(weapon.id)
	assert_bool(_forge()).is_false()


func test_the_altar_burns_from_two_points() -> void:
	_points(1)
	assert_int(_progress.character(&"paladin").free_points()).is_equal(1)
	assert_bool(_altar()).is_false()
	_points(2)
	assert_bool(_altar()).is_true()
	assert_bool(HubSigns.altar_burns(_progress, _assassin)).is_false()


func test_the_altar_burns_for_a_variant_alone() -> void:
	# With 4 points: skill 2 and its variant. What is left costs 3 for the next skill, 2 for the first variant.
	var paladin: CharacterProgress = _progress.character(&"paladin")
	_points(4)
	paladin.unlock(1)
	paladin.buy_variant(1)
	assert_bool(_altar()).is_false()
	_points(5)
	assert_bool(_altar()).is_false()
	_points(6)
	assert_bool(paladin.can_unlock(2)).is_false()
	assert_bool(_altar()).is_true()


func test_the_altar_burns_for_the_next_skill_alone() -> void:
	# Every variant of the known skills is bought, so only the third skill is left.
	var paladin: CharacterProgress = _progress.character(&"paladin")
	_points(2 + 2 + 2)
	paladin.unlock(1)
	paladin.buy_variant(0)
	paladin.buy_variant(1)
	_points(2 + 2 + 2 + 2)
	assert_bool(_altar()).is_false()
	_points(2 + 2 + 2 + 3)
	assert_bool(_altar()).is_true()


func test_the_altar_burns_for_the_last_variant_and_then_never_again() -> void:
	var paladin: CharacterProgress = _progress.character(&"paladin")
	_points(19)
	for skill: int in 4:
		paladin.unlock(skill)
	for skill: int in 4:
		assert_bool(_altar()).is_true()
		assert_bool(paladin.buy_variant(skill)).is_true()
	assert_int(paladin.free_points()).is_equal(0)
	assert_bool(_altar()).is_false()

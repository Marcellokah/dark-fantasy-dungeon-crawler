extends GdUnitTestSuite
## Criteria 7 and 11 of docs/specs/011-hub.md without a file: the hero, the weapons and the trophies.

const RULES: HubRules = preload("res://src/hub/hub_rules.tres")
const RUN_RULES: RunRules = preload("res://src/run/run_rules.tres")
const ROSTER: CharacterRoster = preload("res://src/progression/character_roster.tres")
const ZONES_FOLDER: String = "res://assets/zones"

var _paladin: CharacterData = ROSTER.find(&"paladin")
var _mage: CharacterData = ROSTER.find(&"mage")
var _weapons: WeaponCollection
var _memory: HubMemory
var _changes: int = 0


func before_test() -> void:
	_weapons = WeaponCollection.new(LastingProgress.WEAPON_RULES)
	_weapons.gain_essence(6)
	_weapons.unlock(&"mace")
	_memory = HubMemory.new(RULES, _weapons)
	_changes = 0
	_memory.changed.connect(func() -> void: _changes += 1)


func test_every_zone_has_one_place_on_the_wall() -> void:
	var files: Array[StringName] = []
	for file: String in ResourceLoader.list_directory(ZONES_FOLDER):
		files.append(StringName(file.get_basename()))
	assert_array(RULES.zones).has_size(10).contains_exactly_in_any_order(files)
	for area: int in RunRules.AREAS:
		assert_array(RULES.zones).contains(RUN_RULES.zones(area))


func test_the_first_start_is_a_paladin_with_sword_and_shield() -> void:
	assert_object(_memory.hero).is_same(_paladin)
	assert_str(_memory.weapon_of(_paladin).id).is_equal("sword_and_shield")
	assert_array(_memory.trophies()).is_empty()
	assert_int(_memory.candles()).is_equal(12)


func test_every_hero_starts_with_the_own_first_weapon() -> void:
	for hero: CharacterData in ROSTER.characters:
		assert_object(_memory.weapon_of(hero)).is_same(hero.weapons[0])


func test_the_latest_hero_is_remembered() -> void:
	assert_bool(_memory.choose_hero(_mage)).is_true()
	assert_object(_memory.hero).is_same(_mage)
	assert_int(_changes).is_equal(1)


func test_choosing_the_same_hero_changes_nothing() -> void:
	assert_bool(_memory.choose_hero(_paladin)).is_false()
	assert_int(_changes).is_equal(0)


func test_an_unknown_hero_is_refused() -> void:
	var bard: CharacterData = CharacterData.new()
	bard.id = &"bard"
	for hero: CharacterData in [bard, null]:
		assert_bool(_memory.choose_hero(hero)).is_false()
		assert_bool(_memory.choose_weapon(hero, &"mace")).is_false()
	assert_object(_memory.hero).is_same(_paladin)
	assert_int(_changes).is_equal(0)


func test_every_hero_keeps_the_own_latest_weapon() -> void:
	_weapons.gain_essence(6)
	_weapons.unlock(&"spellbook")
	assert_bool(_memory.choose_weapon(_paladin, &"mace")).is_true()
	assert_bool(_memory.choose_weapon(_mage, &"spellbook")).is_true()
	assert_str(_memory.weapon_of(_paladin).id).is_equal("mace")
	assert_str(_memory.weapon_of(_paladin).display_name).is_equal("Mace")
	assert_str(_memory.weapon_of(_mage).id).is_equal("spellbook")
	assert_bool(_memory.choose_weapon(_paladin, &"sword_and_shield")).is_true()
	assert_str(_memory.weapon_of(_paladin).id).is_equal("sword_and_shield")
	assert_int(_changes).is_equal(3)


@warning_ignore("unused_parameter")
func test_a_weapon_that_cannot_be_held_is_refused(weapon: StringName, test_parameters: Array = [
	[&"greathammer"], [&"staff"], [&"banana"], [&""], [&"sword_and_shield"],
]) -> void:
	assert_bool(_memory.choose_weapon(_paladin, weapon)).is_false()
	assert_str(_memory.weapon_of(_paladin).id).is_equal("sword_and_shield")
	assert_int(_changes).is_equal(0)


func test_unlocking_a_weapon_does_not_change_the_chosen_one() -> void:
	_weapons.gain_essence(10)
	assert_bool(_weapons.unlock(&"greathammer")).is_true()
	assert_str(_memory.weapon_of(_paladin).id).is_equal("sword_and_shield")


func test_a_zone_gives_one_trophy_and_five_candles_once() -> void:
	assert_bool(_memory.defeat_boss(&"gothic_crypt")).is_true()
	assert_bool(_memory.has_trophy(&"gothic_crypt")).is_true()
	assert_bool(_memory.has_trophy(&"bone_chapel")).is_false()
	for again: int in 2:
		assert_array(_memory.trophies()).is_equal([&"gothic_crypt"])
		assert_int(_memory.candles()).is_equal(17)
		assert_bool(_memory.defeat_boss(&"gothic_crypt")).is_false()
	assert_int(_changes).is_equal(1)


func test_all_ten_trophies_light_62_candles_in_the_order_of_the_places() -> void:
	var backwards: Array[StringName] = RULES.zones.duplicate()
	backwards.reverse()
	for zone: StringName in backwards:
		_memory.defeat_boss(zone)
	assert_array(_memory.trophies()).is_equal(RULES.zones)
	assert_int(_memory.trophies().size()).is_equal(10)
	assert_int(_memory.candles()).is_equal(62)


func test_the_trophies_are_the_same_for_every_hero() -> void:
	_memory.defeat_boss(&"gothic_crypt")
	_memory.choose_hero(_mage)
	assert_array(_memory.trophies()).is_equal([&"gothic_crypt"])


func test_an_unknown_zone_gives_nothing() -> void:
	assert_bool(_memory.defeat_boss(&"training_hall")).is_false()
	assert_bool(_memory.has_trophy(&"training_hall")).is_false()
	assert_int(_memory.candles()).is_equal(12)
	assert_int(_changes).is_equal(0)

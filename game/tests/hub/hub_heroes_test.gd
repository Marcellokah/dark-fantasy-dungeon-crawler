extends GdUnitTestSuite
## Criteria 5 and 6 of docs/specs/011-hub.md, and the two players of the same document.

const ROSTER: CharacterRoster = preload("res://src/progression/character_roster.tres")
const HOST: int = 1
const GUEST: int = 2

var _roster: CharacterRoster
var _paladin: CharacterData
var _mage: CharacterData
var _ranger: CharacterData
var _heroes: HubHeroes
var _changes: int = 0


## Here the mage is ready too, so there is somebody to change to.
func before_test() -> void:
	_roster = CharacterRoster.new()
	for character: CharacterData in ROSTER.characters:
		_roster.characters.append(character.duplicate())
	_paladin = _roster.find(&"paladin")
	_mage = _roster.find(&"mage")
	_ranger = _roster.find(&"ranger")
	_mage.ready_to_play = true
	_heroes = HubHeroes.new(_roster)
	_heroes.choose(HOST, _paladin)
	_changes = 0
	_heroes.changed.connect(func() -> void: _changes += 1)


func _kneeling() -> Array:
	return _heroes.kneeling().map(func(hero: CharacterData) -> StringName: return hero.id)


func test_only_the_paladin_is_ready_in_the_game() -> void:
	var ready: Array = ROSTER.characters.filter(func(c: CharacterData) -> bool: return c.ready_to_play)
	assert_array(ready).is_equal([ROSTER.find(&"paladin")])


func test_a_new_character_is_not_ready_until_its_data_says_so() -> void:
	assert_bool(CharacterData.new().ready_to_play).is_false()


func test_everybody_kneels_until_somebody_chooses() -> void:
	assert_array(HubHeroes.new(_roster).kneeling()).has_size(4)
	assert_object(HubHeroes.new(_roster).hero_of(HOST)).is_null()


func test_three_kneel_while_the_paladin_is_played() -> void:
	assert_array(_kneeling()).is_equal([&"assassin", &"mage", &"ranger"])
	assert_bool(_heroes.is_away(_paladin)).is_true()
	assert_bool(_heroes.is_away(_mage)).is_false()


func test_the_previous_hero_kneels_again_after_a_change() -> void:
	assert_bool(_heroes.choose(HOST, _mage)).is_true()
	assert_object(_heroes.hero_of(HOST)).is_same(_mage)
	assert_array(_kneeling()).is_equal([&"assassin", &"paladin", &"ranger"])
	assert_int(_changes).is_equal(1)


func test_an_unfinished_hero_cannot_be_chosen() -> void:
	assert_bool(_heroes.can_choose(HOST, _ranger)).is_false()
	assert_bool(_heroes.choose(HOST, _ranger)).is_false()
	assert_object(_heroes.hero_of(HOST)).is_same(_paladin)
	assert_array(_kneeling()).is_equal([&"assassin", &"mage", &"ranger"])
	assert_int(_changes).is_equal(0)


func test_choosing_the_own_hero_changes_nothing() -> void:
	assert_bool(_heroes.can_choose(HOST, _paladin)).is_false()
	assert_bool(_heroes.choose(HOST, _paladin)).is_false()
	assert_int(_changes).is_equal(0)


func test_only_heroes_of_the_roster_can_be_chosen() -> void:
	var stranger: CharacterData = CharacterData.new()
	stranger.ready_to_play = true
	assert_bool(_heroes.choose(HOST, stranger)).is_false()
	assert_bool(_heroes.choose(HOST, null)).is_false()
	assert_object(_heroes.hero_of(HOST)).is_same(_paladin)


func test_both_players_may_choose_the_same_hero() -> void:
	assert_bool(_heroes.can_choose(GUEST, _paladin)).is_true()
	assert_bool(_heroes.choose(GUEST, _paladin)).is_true()
	assert_object(_heroes.hero_of(HOST)).is_same(_paladin)
	assert_object(_heroes.hero_of(GUEST)).is_same(_paladin)
	assert_array(_kneeling()).is_equal([&"assassin", &"mage", &"ranger"])


func test_a_place_stays_empty_while_one_of_two_plays_its_hero() -> void:
	_heroes.choose(GUEST, _paladin)
	_heroes.choose(HOST, _mage)
	assert_array(_kneeling()).is_equal([&"assassin", &"ranger"])
	_heroes.choose(GUEST, _mage)
	assert_array(_kneeling()).is_equal([&"assassin", &"paladin", &"ranger"])


func test_the_hero_of_a_player_who_left_kneels_again() -> void:
	_heroes.choose(GUEST, _mage)
	_changes = 0
	_heroes.leave(GUEST)
	assert_object(_heroes.hero_of(GUEST)).is_null()
	assert_array(_kneeling()).is_equal([&"assassin", &"mage", &"ranger"])
	assert_int(_changes).is_equal(1)
	_heroes.leave(GUEST)
	assert_int(_changes).is_equal(1)

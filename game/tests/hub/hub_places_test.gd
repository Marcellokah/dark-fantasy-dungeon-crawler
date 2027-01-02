extends GdUnitTestSuite
## Which place the button belongs to, and what is written there: docs/specs/011-hub.md.

const ROSTER: CharacterRoster = preload("res://src/progression/character_roster.tres")

var _places: HubPlaces
var _forge: HubPlace
var _altar: HubPlace


func before_test() -> void:
	_places = HubPlaces.new()
	_forge = HubPlace.new(HubPlace.Kind.FORGE, Vector3(0, 0, 0))
	_altar = HubPlace.new(HubPlace.Kind.ALTAR, Vector3(3, 0, 0))
	_places.places = [_forge, _altar]


func _hero_place(id: StringName, at: Vector3) -> HubPlace:
	var place: HubPlace = HubPlace.for_hero(ROSTER.find(id), at)
	_places.places.append(place)
	return place


func test_a_place_can_be_used_from_two_metres() -> void:
	assert_object(_places.usable_from(Vector3(-2.0, 0, 0))).is_same(_forge)
	assert_object(_places.usable_from(Vector3(0, 0, -2.0))).is_same(_forge)
	assert_object(_places.usable_from(Vector3(-2.05, 0, 0))).is_null()
	assert_object(_places.usable_from(Vector3(-1.5, 0, -1.5))).is_null()


func test_the_closer_of_two_is_used() -> void:
	assert_object(_places.usable_from(Vector3(1.4, 0, 0))).is_same(_forge)
	assert_object(_places.usable_from(Vector3(1.6, 0, 0))).is_same(_altar)
	_places.places = [_altar, _forge]
	assert_object(_places.usable_from(Vector3(1.4, 0, 0))).is_same(_forge)
	assert_object(_places.usable_from(Vector3(1.6, 0, 0))).is_same(_altar)


func test_height_does_not_matter() -> void:
	_altar.position.y = 1.5
	assert_object(_places.usable_from(Vector3(1.6, 0, 0))).is_same(_altar)


func test_nothing_can_be_used_without_places() -> void:
	assert_object(HubPlaces.new().usable_from(Vector3.ZERO)).is_null()


func test_the_reach_can_be_tuned() -> void:
	var rules: PlaceRules = PlaceRules.new()
	rules.reach = 1.0
	_places = HubPlaces.new(rules)
	_places.places = [_forge]
	assert_object(_places.usable_from(Vector3(-1.1, 0, 0))).is_null()
	assert_object(_places.usable_from(Vector3(-0.9, 0, 0))).is_same(_forge)


func test_the_own_place_does_not_take_the_button() -> void:
	var at: Vector3 = Vector3(-1, 0, 0)
	var place: HubPlace = _hero_place(&"paladin", at)
	assert_object(_places.usable_from(at, ROSTER.find(&"paladin"))).is_same(_forge)
	assert_object(_places.usable_from(at, ROSTER.find(&"mage"))).is_same(place)
	assert_object(_places.usable_from(at)).is_same(place)


func test_an_unfinished_hero_is_offered_but_coming_soon() -> void:
	var at: Vector3 = Vector3(20, 0, 0)
	var place: HubPlace = _hero_place(&"ranger", at)
	assert_object(_places.usable_from(at, ROSTER.find(&"paladin"))).is_same(place)
	assert_str(place.label()).is_equal("Ranger")
	assert_str(place.notice()).is_equal("coming soon")


func test_names_are_the_ones_of_the_game() -> void:
	assert_str(_forge.label()).is_equal("Forge")
	assert_str(_altar.label()).is_equal("Altar")
	assert_str(HubPlace.new(HubPlace.Kind.LIFT, Vector3.ZERO).label()).is_equal("Chain Lift")
	assert_str(_hero_place(&"paladin", Vector3.ZERO).label()).is_equal("Paladin")


func test_what_is_ready_has_no_notice() -> void:
	assert_str(_hero_place(&"paladin", Vector3.ZERO).notice()).is_empty()
	assert_str(_forge.notice()).is_empty()

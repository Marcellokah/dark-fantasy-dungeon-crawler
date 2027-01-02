extends GdUnitTestSuite
## The character table and the "Angol nevek" table of docs/specs/002-progression.md.

const ROSTER: CharacterRoster = preload("res://src/progression/character_roster.tres")
const NAMES: Dictionary[StringName, Array] = {
	&"assassin": ["Assassin", "Twin Daggers", "Hooked Chain", "Curved Blade", "Shadow Step", "Venom Blade", "Smoke Veil", "Execute"],
	&"paladin": ["Paladin", "Sword and Shield", "Mace", "Greathammer", "Shield Charge", "Hallowed Ground", "Oath", "Judgement"],
	&"mage": ["Mage", "Staff", "Spellbook", "Bladed Staff", "Flame Burst", "Frost Ring", "Blink", "Meteor"],
	&"ranger": ["Ranger", "Longbow", "Crossbow", "Spear", "Backstep Shot", "Snare Trap", "Hunter's Mark", "Arrow Rain"],
}
const BASE_VALUES: Dictionary[StringName, Vector2] = {
	&"assassin": Vector2(80.0, 120.0),
	&"paladin": Vector2(120.0, 100.0),
	&"mage": Vector2(70.0, 90.0),
	&"ranger": Vector2(90.0, 110.0),
}


func test_every_name_is_the_english_one_in_order() -> void:
	assert_array(ROSTER.characters.map(func(c: CharacterData) -> StringName: return c.id)).is_equal(NAMES.keys())
	for character: CharacterData in ROSTER.characters:
		var shown: Array = [character.display_name]
		assert_int(character.weapons.size()).is_equal(3)
		assert_int(character.skills.size()).is_equal(4)
		for entry: NamedEntry in character.weapons + character.skills:
			shown.append(entry.display_name)
		assert_array(shown).is_equal(NAMES[character.id])


func test_base_health_and_stamina() -> void:
	for id: StringName in BASE_VALUES:
		var sheet: StatSheet = StatSheet.new(ROSTER.find(id).base_stats())
		assert_float(sheet.value(StatModifier.Stat.MAX_HEALTH)).is_equal(BASE_VALUES[id].x)
		assert_float(sheet.value(StatModifier.Stat.MAX_STAMINA)).is_equal(BASE_VALUES[id].y)


func test_ids_follow_the_names_and_are_unique() -> void:
	var seen: Array[StringName] = []
	for character: CharacterData in ROSTER.characters:
		for entry: NamedEntry in character.weapons + character.skills:
			assert_str(entry.id).is_equal(entry.display_name.to_lower().replace("'", "").replace(" ", "_"))
			assert_array(seen).not_contains([entry.id])
			seen.append(entry.id)


func test_unknown_character_is_null() -> void:
	assert_object(ROSTER.find(&"bard")).is_null()

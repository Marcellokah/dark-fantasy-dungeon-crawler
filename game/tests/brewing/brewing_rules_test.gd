extends GdUnitTestSuite
## The data of the five plants, against the tables of docs/specs/002-progression.md.

const RULES: BrewingRules = preload("res://src/brewing/brewing_rules.tres")
const DOOR_RULES: DoorRules = preload("res://src/run/door_rules.tres")
const Stat: Dictionary = StatModifier.Stat
const FLAT: StatModifier.Kind = StatModifier.Kind.FLAT
const PERCENT: StatModifier.Kind = StatModifier.Kind.PERCENT


## Every modifier as [stat, kind, amount].
func _listed(modifiers: Array[StatModifier]) -> Array[Array]:
	var result: Array[Array] = []
	for modifier: StatModifier in modifiers:
		result.append([modifier.stat, modifier.kind, modifier.amount])
	return result


func test_general_numbers() -> void:
	assert_int(RULES.food_cost).is_equal(1)
	assert_int(RULES.potion_cost).is_equal(2)
	assert_int(RULES.max_foods).is_equal(3)
	assert_int(RULES.belt_slots).is_equal(4)
	assert_float(RULES.drink_seconds).is_equal(1.0)


func test_names_are_the_english_ones() -> void:
	var names: Dictionary[StringName, String] = {}
	for plant: Plant in RULES.plants:
		names[plant.id] = plant.display_name
		assert_str(plant.food_name).is_equal(plant.display_name + " Food")
		if plant.id != &"bloodmoss":
			assert_str(plant.potion_name).is_equal(plant.display_name + " Potion")
	assert_dict(names).is_equal({
		&"bloodmoss": "Bloodmoss",
		&"ashroot": "Ashroot",
		&"bonebloom": "Bonebloom",
		&"mistgrass": "Mistgrass",
		&"moonberry": "Moonberry",
	})
	assert_str(RULES.plant(&"bloodmoss").potion_name).is_equal("Healing Potion")


func test_foods() -> void:
	var foods: Dictionary[StringName, Array] = {
		&"bloodmoss": [Stat.MAX_HEALTH, PERCENT, 0.15],
		&"ashroot": [Stat.DAMAGE, PERCENT, 0.1],
		&"bonebloom": [Stat.DEFENCE, FLAT, 15.0],
		&"mistgrass": [Stat.MAX_STAMINA, PERCENT, 0.15],
		&"moonberry": [Stat.COOLDOWN, PERCENT, -0.1],
	}
	for id: StringName in foods:
		assert_array(_listed(RULES.plant(id).food_modifiers)).is_equal([foods[id]])


func test_potions() -> void:
	var potions: Dictionary[StringName, Array] = {
		&"ashroot": [Stat.DAMAGE, PERCENT, 0.25],
		&"bonebloom": [Stat.DEFENCE, FLAT, 50.0],
		&"mistgrass": [Stat.STAMINA_REGEN, PERCENT, 1.0],
	}
	for plant: Plant in RULES.plants:
		var buff: bool = potions.has(plant.id)
		var healing: bool = plant.id == &"bloodmoss"
		assert_array(_listed(plant.potion_modifiers)).is_equal([potions[plant.id]] if buff else [])
		assert_float(plant.potion_seconds).is_equal(20.0 if buff else 1.5 if healing else 0.0)
		assert_float(plant.heal_share).is_equal(0.4 if healing else 0.0)
		assert_bool(plant.readies_skills).is_equal(plant.id == &"moonberry")


func test_every_plant_of_the_doors_is_known() -> void:
	for id: StringName in DOOR_RULES.plants:
		assert_object(RULES.plant(id)).is_not_null()
	assert_object(RULES.plant(&"nettle")).is_null()

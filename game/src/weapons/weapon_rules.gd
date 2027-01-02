class_name WeaponRules
extends Resource
## The tunable numbers of unlocking and upgrading weapons. Which weapons exist comes from the character data.

@export var roster: CharacterRoster
## Boss essence to unlock a weapon, by its place in the list. The first weapon is free, so its price is unused.
@export var unlock_costs: Array[int] = [0, 6, 10]
## Boss essence for each level from the second one on. Its length sets the highest level.
@export var level_costs: Array[int] = [3, 5, 7, 9]
## Extra damage per level above the first. 0.02 means +2%.
@export_range(0.0, 1.0, 0.01) var damage_per_level: float = 0.02

## Weapon ids by character id. The first weapon of each character is unlocked from the start.
var weapons: Dictionary[StringName, Array]:
	get:
		var result: Dictionary[StringName, Array] = {}
		for character: CharacterData in roster.characters:
			result[character.id] = character.weapons.map(func(weapon: NamedEntry) -> StringName: return weapon.id)
		return result


func max_level() -> int:
	return level_costs.size() + 1


## The place of a weapon in its character's list, or -1 when no character has it.
func slot(weapon: StringName) -> int:
	for ids: Array in weapons.values():
		var index: int = ids.find(weapon)
		if index >= 0:
			return index
	return -1


## The ids of the weapons every new game starts with, one per character.
func starting_weapons() -> Array[StringName]:
	var result: Array[StringName] = []
	for ids: Array in weapons.values():
		result.append(ids[0])
	return result

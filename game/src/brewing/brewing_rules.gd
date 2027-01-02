class_name BrewingRules
extends Resource
## The tunable numbers of cooking and drinking, and the plants there are.

@export var plants: Array[Plant] = []
@export_range(1, 10) var food_cost: int = 1
@export_range(1, 10) var potion_cost: int = 2
## How many different foods can work at once.
@export_range(1, 10) var max_foods: int = 3
## Every potion takes one slot, also when there are more of the same kind.
@export_range(1, 10) var belt_slots: int = 4
@export_range(0.0, 10.0, 0.1, "suffix:s") var drink_seconds: float = 1.0


## Null when there is no such plant.
func plant(id: StringName) -> Plant:
	for candidate: Plant in plants:
		if candidate.id == id:
			return candidate
	return null

class_name Cooking
extends RefCounted
## Turns plants into food and potions in a rest room. A refused meal or potion costs nothing.

## Why something cannot be made, for the screen to tell.
enum Problem { NONE, TOO_FEW_PLANTS, BELT_FULL, TOO_MANY_FOODS, ALREADY_EATEN }

var _pouch: PlantPouch
var _belt: PotionBelt
var _foods: FoodEffects
var _rules: BrewingRules


func _init(pouch: PlantPouch, belt: PotionBelt, foods: FoodEffects, rules: BrewingRules) -> void:
	_pouch = pouch
	_belt = belt
	_foods = foods
	_rules = rules


func potion_problem(plant: Plant) -> Problem:
	if _belt.is_full():
		return Problem.BELT_FULL
	if _pouch.count(plant) < _rules.potion_cost:
		return Problem.TOO_FEW_PLANTS
	return Problem.NONE


func food_problem(plant: Plant) -> Problem:
	if _foods.active().has(plant):
		return Problem.ALREADY_EATEN
	if _foods.is_full():
		return Problem.TOO_MANY_FOODS
	if _pouch.count(plant) < _rules.food_cost:
		return Problem.TOO_FEW_PLANTS
	return Problem.NONE


## Puts one potion on the belt. Returns whether it was made.
func brew(plant: Plant) -> bool:
	if potion_problem(plant) != Problem.NONE:
		return false
	_pouch.take(plant, _rules.potion_cost)
	return _belt.add(plant)


## Makes the food and eats it at once. Returns whether it was eaten.
func eat(plant: Plant) -> bool:
	if food_problem(plant) != Problem.NONE:
		return false
	_pouch.take(plant, _rules.food_cost)
	return _foods.eat(plant)

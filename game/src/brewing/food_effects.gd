class_name FoodEffects
extends RefCounted
## The foods working on a player. They last until the next rest room, not for a time.
## Cooking decides about the plants, this only about the effects.

signal changed

var _sheet: StatSheet
var _health: Health
var _rules: BrewingRules
var _active: Array[Plant] = []


func _init(sheet: StatSheet, health: Health, rules: BrewingRules) -> void:
	_sheet = sheet
	_health = health
	_rules = rules


## In the order they were eaten.
func active() -> Array[Plant]:
	return _active.duplicate()


func is_full() -> bool:
	return _active.size() >= _rules.max_foods


## Returns false when it already works or there are too many.
func eat(plant: Plant) -> bool:
	if is_full() or _active.has(plant):
		return false
	_active.append(plant)
	_health.add_and_grow(_source(plant), plant.food_modifiers)
	changed.emit()
	return true


## Ends every food. Call it when the player enters a rest room.
func wear_off() -> void:
	if _active.is_empty():
		return
	var ended: Array[Plant] = _active
	_active = []
	for plant: Plant in ended:
		_sheet.remove(_source(plant))
	changed.emit()


func _source(plant: Plant) -> StringName:
	return StringName("food_" + plant.id)

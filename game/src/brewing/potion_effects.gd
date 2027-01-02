class_name PotionEffects
extends RefCounted
## The potions working on a player and the time they have left. Drinking advances it.

## An effect started, restarted or ended. The time left changes without it.
signal changed
## Every skill can be used again.
signal skills_readied

## Adding up frame times leaves tiny remainders, which must not delay an end by a frame.
const TIME_SLACK: float = 0.0001

var _sheet: StatSheet
var _health: Health
var _time_left: Dictionary[Plant, float] = {}
## All the health a potion gives, and how much of it was given so far.
var _heal_total: Dictionary[Plant, float] = {}
var _heal_given: Dictionary[Plant, int] = {}


func _init(sheet: StatSheet, health: Health) -> void:
	_sheet = sheet
	_health = health


## In the order they were first drunk.
func active() -> Array[Plant]:
	return _time_left.keys()


## Seconds, zero when it does not work.
func time_left(plant: Plant) -> float:
	return _time_left.get(plant, 0.0)


## The same potion again restarts its effect, it does not add up.
func start(plant: Plant) -> void:
	if plant.potion_seconds > 0.0:
		_time_left[plant] = plant.potion_seconds
		_heal_total[plant] = plant.heal_share * _health.maximum()
		_heal_given[plant] = 0
		_sheet.add(_source(plant), plant.potion_modifiers)
		changed.emit()
	if plant.readies_skills:
		skills_readied.emit()


func advance(delta: float) -> void:
	for plant: Plant in active():
		_time_left[plant] = maxf(0.0, _time_left[plant] - delta)
		if _time_left[plant] <= TIME_SLACK:
			_time_left[plant] = 0.0
		_heal(plant)
		if _time_left[plant] == 0.0 or (plant.heal_share > 0.0 and _health.current <= 0):
			_end(plant)


## Ends every effect before its time, as at the end of a run.
func clear() -> void:
	for plant: Plant in active():
		_end(plant)


## Counted from the whole time passed, so the frame rate does not change the sum.
func _heal(plant: Plant) -> void:
	var passed: float = 1.0 - _time_left[plant] / plant.potion_seconds
	var due: int = floori(_heal_total[plant] * passed + Health.ROUNDING_SLACK)
	var missing: int = due - _heal_given[plant]
	_heal_given[plant] = due
	_health.heal(missing)


func _end(plant: Plant) -> void:
	_time_left.erase(plant)
	_heal_total.erase(plant)
	_heal_given.erase(plant)
	_sheet.remove(_source(plant))
	changed.emit()


func _source(plant: Plant) -> StringName:
	return StringName("potion_" + plant.id)

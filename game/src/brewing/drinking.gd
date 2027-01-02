class_name Drinking
extends RefCounted
## Drinking the chosen potion takes time and can be interrupted. The potion leaves the belt only at the
## end. Call advance() from the physics step, and interrupt() when the player is hit.

signal started(plant: Plant)
## The potion is gone and its effect has started.
signal finished(plant: Plant)
## The potion is still on the belt.
signal interrupted(plant: Plant)

const TIME_SLACK: float = 0.0001

## The potion being drunk, or null. Changing the selection does not change it.
var current: Plant = null
## Seconds until the potion is drunk.
var time_left: float = 0.0

var _belt: PotionBelt
var _effects: PotionEffects
var _rules: BrewingRules


func _init(belt: PotionBelt, effects: PotionEffects, rules: BrewingRules) -> void:
	_belt = belt
	_effects = effects
	_rules = rules


func is_drinking() -> bool:
	return current != null


## Returns false when the belt is empty or the player is already drinking.
func start() -> bool:
	if is_drinking() or _belt.selected == null:
		return false
	current = _belt.selected
	time_left = _rules.drink_seconds
	started.emit(current)
	return true


func interrupt() -> void:
	if not is_drinking():
		return
	var plant: Plant = current
	current = null
	interrupted.emit(plant)


## Also advances the effects. The step is split where the potion is drunk, so the frame rate does not
## alter the result.
func advance(delta: float) -> void:
	if not is_drinking():
		_effects.advance(delta)
		return
	var before: float = minf(delta, time_left)
	time_left -= before
	_effects.advance(before)
	# Listeners of the effects may have interrupted it.
	if is_drinking() and time_left <= TIME_SLACK:
		_finish()
	_effects.advance(delta - before)


func _finish() -> void:
	var plant: Plant = current
	current = null
	if _belt.take(plant):
		_effects.start(plant)
		finished.emit(plant)

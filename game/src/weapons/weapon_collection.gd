class_name WeaponCollection
extends RefCounted
## The lasting weapon progress: boss essence, shared by all characters, and the level of every weapon.

signal changed

## Why a weapon cannot be unlocked or upgraded.
enum Problem { NONE, UNKNOWN_WEAPON, ALREADY_UNLOCKED, LOCKED, MAX_LEVEL, NOT_ENOUGH_ESSENCE }

## The StatSheet source of the weapon level bonus.
const DAMAGE_SOURCE: StringName = &"weapon_level"
## Larger JSON numbers are no longer exact.
const _MAX_SAVED_NUMBER: int = 9007199254740992

## Boss essence still to spend.
var essence: int:
	get:
		return _essence

var _rules: WeaponRules
var _essence: int = 0
## Unlocked weapons only.
var _levels: Dictionary[StringName, int] = {}


func _init(rules: WeaponRules) -> void:
	_rules = rules
	for weapon: StringName in rules.starting_weapons():
		_levels[weapon] = 1


func gain_essence(amount: int) -> void:
	var gained: int = mini(amount, _MAX_SAVED_NUMBER - _essence)
	if gained > 0:
		_essence += gained
		changed.emit()


## From 1 up, or 0 while the weapon is locked.
func level(weapon: StringName) -> int:
	return _levels.get(weapon, 0)


func is_unlocked(weapon: StringName) -> bool:
	return level(weapon) > 0


## The price of the next step: unlocking a locked weapon, otherwise its next level.
## 0 when there is nothing left to buy.
func next_cost(weapon: StringName) -> int:
	var slot: int = _rules.slot(weapon)
	if slot < 0 or level(weapon) >= _rules.max_level():
		return 0
	return _rules.level_costs[level(weapon) - 1] if is_unlocked(weapon) else _rules.unlock_costs[slot]


func unlock_problem(weapon: StringName) -> Problem:
	if _rules.slot(weapon) < 0:
		return Problem.UNKNOWN_WEAPON
	if is_unlocked(weapon):
		return Problem.ALREADY_UNLOCKED
	return _price_problem(weapon)


## Unlocks at level 1. Returns false and changes nothing when there is a problem.
func unlock(weapon: StringName) -> bool:
	return _buy(weapon, unlock_problem(weapon))


func upgrade_problem(weapon: StringName) -> Problem:
	if _rules.slot(weapon) < 0:
		return Problem.UNKNOWN_WEAPON
	if not is_unlocked(weapon):
		return Problem.LOCKED
	if level(weapon) >= _rules.max_level():
		return Problem.MAX_LEVEL
	return _price_problem(weapon)


## Raises the level by one. Returns false and changes nothing when there is a problem.
func upgrade(weapon: StringName) -> bool:
	return _buy(weapon, upgrade_problem(weapon))


## What the weapon's level adds to its damage. Goes into a StatSheet under DAMAGE_SOURCE.
func damage_modifiers(weapon: StringName) -> Array[StatModifier]:
	return [StatModifier.percent(StatModifier.Stat.DAMAGE, maxi(0, level(weapon) - 1) * _rules.damage_per_level)]


## Plain data that survives JSON.
func to_dict() -> Dictionary[String, Variant]:
	var levels: Dictionary[String, int] = {}
	for weapon: StringName in _levels:
		levels[String(weapon)] = _levels[weapon]
	return {"essence": _essence, "levels": levels}


## Rebuilds saved progress, or returns null when the data is damaged or impossible under the rules.
static func from_dict(data: Dictionary, rules: WeaponRules) -> WeaponCollection:
	var saved_essence: int = _whole_number(data.get("essence"))
	var saved_levels: Variant = data.get("levels")
	if saved_essence < 0 or not saved_levels is Dictionary:
		return null
	var result: WeaponCollection = WeaponCollection.new(rules)
	result._essence = saved_essence
	for key: Variant in saved_levels:
		if not (key is String or key is StringName) or rules.slot(StringName(key)) < 0:
			return null
		var saved_level: int = _whole_number(saved_levels[key])
		if saved_level < 1 or saved_level > rules.max_level():
			return null
		result._levels[StringName(key)] = saved_level
	return result


func _price_problem(weapon: StringName) -> Problem:
	return Problem.NONE if _essence >= next_cost(weapon) else Problem.NOT_ENOUGH_ESSENCE


func _buy(weapon: StringName, problem: Problem) -> bool:
	if problem != Problem.NONE:
		return false
	_essence -= next_cost(weapon)
	_levels[weapon] = level(weapon) + 1
	changed.emit()
	return true


## JSON turns every number into a float. Negative for anything that is not a whole number from 0 up.
static func _whole_number(value: Variant) -> int:
	if value is int:
		return value if value <= _MAX_SAVED_NUMBER else -1
	if value is float and value >= 0.0 and value <= float(_MAX_SAVED_NUMBER) and value == floorf(value):
		return int(value)
	return -1

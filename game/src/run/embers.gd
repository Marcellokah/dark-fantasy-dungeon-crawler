class_name Embers
extends RefCounted
## The embers of one player and the upgrades bought with them. Both last until the end of the run.

signal changed

## Why an upgrade cannot be bought, for the screen to tell.
enum Problem { NONE, TOO_FEW_EMBERS, ALL_STEPS_BOUGHT }

## Embers still to spend.
var amount: int:
	get:
		return _amount

var _sheet: StatSheet
var _health: Health
var _rules: EmberRules
var _amount: int = 0
var _steps: Dictionary[StatModifier, int] = {}


func _init(sheet: StatSheet, health: Health, rules: EmberRules) -> void:
	_sheet = sheet
	_health = health
	_rules = rules


## Everything on the price list. Each one describes what a single step of it gives.
func upgrades() -> Array[StatModifier]:
	return _rules.upgrades.duplicate()


## How often this upgrade was bought.
func steps(upgrade: StatModifier) -> int:
	return _steps.get(upgrade, 0)


## The price of the next step, the same for every upgrade.
func price() -> int:
	var bought: int = 0
	for count: int in _steps.values():
		bought += count
	return _rules.first_price + bought * _rules.price_step


func problem(upgrade: StatModifier) -> Problem:
	if steps(upgrade) >= _rules.max_steps:
		return Problem.ALL_STEPS_BOUGHT
	return Problem.TOO_FEW_EMBERS if _amount < price() else Problem.NONE


func gain(embers: int) -> void:
	if embers > 0:
		_amount += embers
		changed.emit()


## Returns false and changes nothing when there is a problem.
func buy(upgrade: StatModifier) -> bool:
	if problem(upgrade) != Problem.NONE:
		return false
	_amount -= price()
	_steps[upgrade] = steps(upgrade) + 1
	var modifiers: Array[StatModifier] = []
	modifiers.resize(_steps[upgrade])
	modifiers.fill(upgrade)
	_health.add_and_grow(_source(upgrade), modifiers)
	changed.emit()
	return true


## Loses the embers and the upgrades, as at the end of a run.
func clear() -> void:
	_amount = 0
	for upgrade: StatModifier in _steps:
		_sheet.remove(_source(upgrade))
	_steps.clear()
	changed.emit()


func _source(upgrade: StatModifier) -> StringName:
	return StringName("ember_upgrade_%d" % _rules.upgrades.find(upgrade))

class_name Stamina
extends RefCounted
## Current stamina on top of a stat sheet: spending, the pause before refilling, and sprinting.
## When an ActionRunner uses it, the runner advances it.

signal changed

## Adding up frame times leaves tiny remainders, which must still count as empty.
const EMPTY_SLACK: float = 0.0001

var current: float
var rules: CombatRules
## The state of the button, set by the controller. See is_shield_up().
var shield_held: bool = false
## Set by the ActionRunner while the character cannot act.
var staggered: bool = false
var moving: bool = false
## The state of the button. After running out, only a new press starts a sprint.
var sprint_held: bool = false:
	set(held):
		if held and not sprint_held:
			_sprint_ready = current > 0.0
		sprint_held = held

var _sheet: StatSheet
var _wait: float = 0.0
var _sprint_ready: bool = false
var _in_action: bool = false


func _init(sheet: StatSheet, combat_rules: CombatRules = CombatRules.new()) -> void:
	_sheet = sheet
	rules = combat_rules
	current = maximum()
	_sheet.changed.connect(_fit_to_maximum)


func maximum() -> float:
	return _sheet.value(StatModifier.Stat.MAX_STAMINA)


## Anything above zero is enough, the cost may take it down to zero.
func can_afford(cost: float) -> bool:
	return cost <= 0.0 or current > 0.0


## Takes up to this much, and restarts the pause before refilling.
func spend(cost: float) -> void:
	_wait = rules.refill_delay
	_set_current(current - cost)


func is_sprinting() -> bool:
	return sprint_held and _sprint_ready and moving and not shield_held and _is_free()


## The shield is down during actions and staggering, and without stamina.
func is_shield_up() -> bool:
	return shield_held and current > 0.0 and _is_free()


## Called while an action runs: no refilling and no sprint, and the pause starts at its end.
func hold() -> void:
	_in_action = true
	_wait = rules.refill_delay


## The action ended early.
func release() -> void:
	_in_action = false


func advance(delta: float) -> void:
	_in_action = false
	var left: float = delta
	if is_sprinting():
		var sprint_time: float = left
		if rules.sprint_cost > 0.0:
			sprint_time = minf(left, current / rules.sprint_cost)
		left -= sprint_time
		spend(sprint_time * rules.sprint_cost)
	var waited: float = minf(left, _wait)
	_wait -= waited
	left -= waited
	if left > 0.0 and current < maximum():
		var share: float = rules.shield_refill_share if shield_held and _is_free() else 1.0
		_set_current(current + left * share * _sheet.value(StatModifier.Stat.STAMINA_REGEN))


func _is_free() -> bool:
	return not _in_action and not staggered


func _set_current(value: float) -> void:
	current = clampf(value, 0.0, maximum())
	if current < EMPTY_SLACK:
		current = 0.0
		_sprint_ready = false
	changed.emit()


func _fit_to_maximum() -> void:
	_set_current(current)

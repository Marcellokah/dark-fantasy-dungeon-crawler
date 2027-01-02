class_name LockOn
extends RefCounted
## Decides whether the lock on an enemy starts and how long it lasts. Needs no scene.

## Adding up frame times leaves tiny remainders, which must not end the lock a step early.
const TIME_SLACK: float = 0.0001

var active: bool = false

var _rules: LockRules
var _hidden_for: float = 0.0


func _init(rules: LockRules) -> void:
	_rules = rules


func can_start(distance: float, in_sight: bool) -> bool:
	return in_sight and distance <= _rules.start_range


func start() -> void:
	active = true
	_hidden_for = 0.0


func stop() -> void:
	active = false


func advance(delta: float, distance: float, in_sight: bool) -> void:
	_hidden_for = 0.0 if in_sight else _hidden_for + delta
	if distance > _rules.end_range or _hidden_for > _rules.hidden_time + TIME_SLACK:
		stop()

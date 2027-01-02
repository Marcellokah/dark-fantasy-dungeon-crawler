class_name AttackPicker
extends RefCounted
## Chooses attacks by weight, but never the same one too many times in a row.

var _rules: EnemyRules
var _random: RandomNumberGenerator
var _last: EnemyAttack = null
var _repeats: int = 0


func _init(rules: EnemyRules, random: RandomNumberGenerator) -> void:
	_rules = rules
	_random = random


func pick() -> EnemyAttack:
	var total: float = 0.0
	for attack: EnemyAttack in _rules.attacks:
		total += _weight(attack)
	var roll: float = _random.randf() * total
	var chosen: EnemyAttack = null
	for attack: EnemyAttack in _rules.attacks:
		if _weight(attack) <= 0.0:
			continue
		chosen = attack
		roll -= attack.weight
		if roll < 0.0:
			break
	_repeats = _repeats + 1 if chosen == _last else 1
	_last = chosen
	return chosen


func _weight(attack: EnemyAttack) -> float:
	if attack == _last and _repeats >= _rules.max_repeats and _has_alternative():
		return 0.0
	return attack.weight


## Whether another attack than the last one has a chance.
func _has_alternative() -> bool:
	for attack: EnemyAttack in _rules.attacks:
		if attack != _last and attack.weight > 0.0:
			return true
	return false

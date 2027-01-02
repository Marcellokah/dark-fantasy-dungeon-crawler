class_name Poise
extends RefCounted
## Adds up recent damage and tells when it is enough to interrupt the enemy.

const TIME_SLACK: float = ActionRunner.TIME_SLACK

var _rules: EnemyRules
var _immune: float = 0.0
## Age in seconds and damage of each recent hit.
var _hits: Array[Vector2] = []


func _init(rules: EnemyRules) -> void:
	_rules = rules


func advance(delta: float) -> void:
	_immune = maxf(0.0, _immune - delta)
	var recent: Array[Vector2] = []
	for hit: Vector2 in _hits:
		hit.x += delta
		if hit.x <= _rules.poise_window + TIME_SLACK:
			recent.append(hit)
	_hits = recent


## Returns true if this hit interrupts the enemy.
func hit(damage: float) -> bool:
	if _immune > TIME_SLACK:
		return false
	_hits.append(Vector2(0.0, damage))
	var total: float = 0.0
	for recent: Vector2 in _hits:
		total += recent.y
	if total < _rules.poise:
		return false
	_hits.clear()
	_immune = _rules.poise_stagger + _rules.poise_immunity
	return true

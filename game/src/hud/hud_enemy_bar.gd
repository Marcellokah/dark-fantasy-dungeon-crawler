class_name HudEnemyBar
extends RefCounted
## The bar above the head of one enemy: what it shows, and when.
## Whether it fits on the screen, and whether a wall hides the head, is up to the scene.

var bar: HudHealthBar
## Whether the player has locked on to this enemy. Does not count once it is dead.
var targeted: bool = false

var _rules: HudRules
var _fader: HudFader


func _init(rules: HudRules, health: Health) -> void:
	_rules = rules
	_fader = HudFader.new(rules)
	bar = HudHealthBar.new(rules, health, rules.enemy_bar_length)
	bar.hurt.connect(_on_hurt)


func opacity() -> float:
	return _fader.opacity


func advance(delta: float) -> void:
	bar.advance(delta)
	if targeted and bar.health.current > 0:
		_fader.keep_up(delta)
	else:
		_fader.advance(delta)


func _on_hurt() -> void:
	_fader.wake(_rules.enemy_hurt_time if bar.health.current > 0 else _rules.enemy_dead_time)

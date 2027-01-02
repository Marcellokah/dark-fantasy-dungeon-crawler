class_name HudHealthBar
extends RefCounted
## What a health bar shows: the red part, and the yellow part that was just lost.
## Red goes from 0 to red_end(), yellow from there to yellow_end(), in HUD pixels.

## Health was lost by a hit. A falling maximum is not a hit.
signal hurt

var health: Health

var _rules: HudRules
var _fixed_length: int
var _last_current: int
var _last_maximum: int
## Where the yellow part ends, in health.
var _loss_top: int = 0
var _since_loss: float = INF


## Without a fixed length the bar grows with the maximum health.
func _init(rules: HudRules, shown_health: Health, fixed_length: int = 0) -> void:
	_rules = rules
	health = shown_health
	_fixed_length = fixed_length
	_last_current = health.current
	_last_maximum = health.maximum()
	health.changed.connect(_on_health_changed)


func length() -> int:
	return _fixed_length if _fixed_length > 0 else _rules.bar_length(health.maximum())


func red_end() -> int:
	return HudRules.filled(health.current, health.maximum(), length())


## The same as red_end() when there is no yellow part.
func yellow_end() -> int:
	if yellow_opacity() <= 0.0:
		return red_end()
	return maxi(red_end(), HudRules.filled(_loss_top, health.maximum(), length()))


func yellow_opacity() -> float:
	if _loss_top <= health.current:
		return 0.0
	var fading: float = _since_loss - _rules.loss_hold_time
	return clampf(1.0 - fading / _rules.loss_fade_time, 0.0, 1.0)


func advance(delta: float) -> void:
	_since_loss += delta


## Health reports every change on its own, so a hit and a new maximum never arrive together.
func _on_health_changed() -> void:
	var before: int = _last_current
	var same_maximum: bool = health.maximum() == _last_maximum
	_last_current = health.current
	_last_maximum = health.maximum()
	if same_maximum and health.current < before:
		# A loss that can still be seen is shown together with the new one.
		_loss_top = maxi(before, _loss_top) if yellow_opacity() > 0.0 else before
		_since_loss = 0.0
		hurt.emit()
	# What the healing covered, or the shorter bar cut off, never comes back.
	_loss_top = mini(_loss_top, _last_maximum)
	if _loss_top <= health.current:
		_loss_top = 0

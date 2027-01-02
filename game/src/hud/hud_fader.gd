class_name HudFader
extends RefCounted
## How visible one part of the HUD is. wake() brings it up, and it fades out when its time is over.
## Each step calls exactly one of advance(), freeze() and keep_up().

const TIME_SLACK: float = ActionRunner.TIME_SLACK

## 0: cannot be seen, 1: fully visible.
var opacity: float = 0.0

var _rules: HudRules
var _time_left: float = 0.0


func _init(rules: HudRules) -> void:
	_rules = rules


## Visible for this long from now. Replaces the time that was left.
func wake(seconds: float) -> void:
	_time_left = seconds


## Time passes: stays up while it has time left, then fades out.
func advance(delta: float) -> void:
	var up: float = _pass_time(delta)
	if up > 0.0:
		_rise(up)
	_change(-(delta - up) / _rules.fade_out_time)


## No time passes: what is visible stays so, what was woken still comes up.
func freeze(delta: float) -> void:
	if _time_left > 0.0:
		_rise(delta)


## Visible for another reason, while its own time passes.
func keep_up(delta: float) -> void:
	_pass_time(delta)
	_rise(delta)


## Returns how much of the step was within the time left.
func _pass_time(delta: float) -> float:
	var passed: float = minf(delta, _time_left)
	_time_left -= passed
	if _time_left < TIME_SLACK:
		_time_left = 0.0
	return passed


func _rise(delta: float) -> void:
	_change(delta / _rules.fade_in_time)


func _change(amount: float) -> void:
	opacity = clampf(opacity + amount, 0.0, 1.0)

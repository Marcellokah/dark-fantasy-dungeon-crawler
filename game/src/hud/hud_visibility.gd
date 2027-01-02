class_name HudVisibility
extends RefCounted
## Which fixed part of the HUD can be seen, and how much. Everything comes up for a fight and fades out
## in calm. Low health keeps the health bar, a change of stamina brings up only the stamina bar.
## Only reads the game. The HUD calls advance() once per frame, and advances the bars itself.

var target_locked: bool = false
## With an open menu nothing fades out. Only a fight, a hit or low health brings up what was hidden.
var menu_open: bool = false

var _rules: HudRules
var _health_bar: HudHealthBar
var _stamina: Stamina
var _pursuit: HudPursuit
var _health_fader: HudFader
var _stamina_fader: HudFader
var _rest_fader: HudFader
var _last_stamina: float
var _last_maximum_stamina: float


func _init(rules: HudRules, health_bar: HudHealthBar, stamina: Stamina, pursuit: HudPursuit) -> void:
	_rules = rules
	_health_bar = health_bar
	_stamina = stamina
	_pursuit = pursuit
	_health_fader = HudFader.new(rules)
	_stamina_fader = HudFader.new(rules)
	_rest_fader = HudFader.new(rules)
	_last_stamina = stamina.current
	_last_maximum_stamina = stamina.maximum()
	health_bar.hurt.connect(_wake_all)


func health_opacity() -> float:
	return _health_fader.opacity


func stamina_opacity() -> float:
	return _stamina_fader.opacity


## Of everything that is neither the health nor the stamina bar.
func rest_opacity() -> float:
	return _rest_fader.opacity


## Something happened that the HUD shows: another potion, a drink, a skill, a new effect or embers.
func notify() -> void:
	_wake_all(menu_open)


func advance(delta: float) -> void:
	var fighting: bool = target_locked or _pursuit.is_chased()
	if fighting:
		_wake_all()
	if _has_stamina_moved() and _may_wake(_stamina_fader, menu_open):
		_stamina_fader.wake(_rules.calm_time)
	var low: bool = _is_health_low()
	if low:
		_health_fader.wake(_rules.calm_time)
	var frozen: bool = fighting or menu_open
	_step(_health_fader, delta, frozen or low)
	_step(_stamina_fader, delta, frozen)
	_step(_rest_fader, delta, frozen)


func _step(fader: HudFader, delta: float, frozen: bool) -> void:
	if frozen:
		fader.freeze(delta)
	else:
		fader.advance(delta)


func _wake_all(only_visible: bool = false) -> void:
	for fader: HudFader in [_health_fader, _stamina_fader, _rest_fader]:
		if _may_wake(fader, only_visible):
			fader.wake(_rules.calm_time)


func _may_wake(fader: HudFader, only_visible: bool) -> bool:
	return not only_visible or fader.opacity > 0.0


func _is_health_low() -> bool:
	var health: Health = _health_bar.health
	return health.current <= health.maximum() * _rules.low_health_share + Health.ROUNDING_SLACK


## Spent or refilled. What a falling maximum cuts off does not count, as with health.
func _has_stamina_moved() -> bool:
	var moved: bool = _stamina.current != _last_stamina and _stamina.maximum() == _last_maximum_stamina
	_last_stamina = _stamina.current
	_last_maximum_stamina = _stamina.maximum()
	return moved

class_name Defender
extends RefCounted
## Decides what happens when a strike reaches the player: evaded, parried, blocked or hurt.
## Call advance() from the physics step, it also advances the actions and the stamina.

## EVADED also covers the short protection after being hurt.
enum Result { EVADED, PARRIED, BLOCKED, GUARD_BROKEN, HURT }

const TIME_SLACK: float = ActionRunner.TIME_SLACK
## In degrees. Rounding must not decide at exactly the limit.
const ANGLE_SLACK: float = 0.001

var rules: CombatRules
## The horizontal direction the player looks in.
var facing: Vector3 = Vector3.FORWARD

var _health: Health
var _stamina: Stamina
var _runner: ActionRunner
var _protected: float = 0.0


func _init(health: Health, stamina: Stamina, runner: ActionRunner) -> void:
	_health = health
	_stamina = stamina
	_runner = runner
	rules = runner.rules


func advance(delta: float) -> void:
	if not _runner.paused:
		_protected = maxf(0.0, _protected - delta)
	_runner.advance(delta)


## Takes one strike. The direction points from the player to the attacker.
func receive(damage: float, to_attacker: Vector3) -> Result:
	var guard: CombatAction.Guard = _runner.active_guard()
	var in_front: bool = _is_in_front(to_attacker)
	# First, so a well-timed parry is rewarded even right after being hurt.
	if guard == CombatAction.Guard.PARRY and in_front:
		return Result.PARRIED
	if _protected > TIME_SLACK or guard == CombatAction.Guard.EVADE:
		return Result.EVADED
	if in_front and _stamina.is_shield_up():
		return _block(damage)
	_health.hit(damage)
	_runner.stagger(rules.hurt_stagger)
	_protected = _runner.stagger_left + rules.hurt_protection
	return Result.HURT


func _block(damage: float) -> Result:
	_stamina.spend(damage)
	if _stamina.current > 0.0:
		return Result.BLOCKED
	_runner.stagger(rules.guard_break_stagger)
	return Result.GUARD_BROKEN


func _is_in_front(to_attacker: Vector3) -> bool:
	var flat_facing: Vector2 = Vector2(facing.x, facing.z)
	var flat_attacker: Vector2 = Vector2(to_attacker.x, to_attacker.z)
	return absf(rad_to_deg(flat_facing.angle_to(flat_attacker))) <= rules.front_angle + ANGLE_SLACK

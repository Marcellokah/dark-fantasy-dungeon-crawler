class_name PlayerMotion
extends RefCounted
## Where the player moves and looks, without a scene. Call advance() from the physics step; it also
## advances the defender, and with it the actions and the stamina. Steps are split at every change of
## the running action, so the frame rate does not alter the distances.

## Horizontal, at most one unit long. The direction of the movement input in the world.
var wish: Vector3 = Vector3.ZERO
## From the player to the enemy the camera is locked on to, or zero.
var target: Vector3 = Vector3.ZERO
## From the player to every enemy that an attack must not step into.
var obstacles: Array[Vector3] = []

var _rules: MovementRules
var _defender: Defender
var _stamina: Stamina
var _runner: ActionRunner
var _roll_direction: Vector3 = Vector3.ZERO


func _init(rules: MovementRules, defender: Defender, stamina: Stamina, runner: ActionRunner) -> void:
	_rules = rules
	_defender = defender
	_stamina = stamina
	_runner = runner
	_runner.started.connect(_on_started)


## Returns the horizontal way to go in this step.
func advance(delta: float) -> Vector3:
	_stamina.moving = not wish.is_zero_approx()
	if _runner.paused:
		return Vector3.ZERO
	var moved: Vector3 = Vector3.ZERO
	var left: float = delta
	while left > 0.0:
		var step: float = minf(left, _runner.time_to_change())
		moved += _move(step, moved)
		_defender.advance(step)
		left -= step
	return moved


func _move(seconds: float, moved: Vector3) -> Vector3:
	var action: CombatAction = _runner.current
	if action == null:
		if _runner.is_staggered():
			return Vector3.ZERO
		_turn(_rules.turn_speed * seconds, moved)
		return wish * _speed() * seconds
	if action.travels_throughout:
		return _roll_direction * action.travel * seconds / action.duration()
	if _runner.phase() != ActionRunner.Phase.WINDUP:
		return Vector3.ZERO
	_turn(_rules.windup_turn_speed * seconds, moved)
	return _defender.facing * _free_way(action.travel * seconds / action.windup, moved)


func _speed() -> float:
	if _stamina.is_shield_up():
		return _rules.block_speed
	return _rules.sprint_speed if _stamina.is_sprinting() else _rules.run_speed


func _turn(degrees: float, moved: Vector3) -> void:
	var wanted: Vector3 = wish if target.is_zero_approx() else target - moved
	wanted.y = 0.0
	if wanted.is_zero_approx():
		return
	var limit: float = deg_to_rad(degrees)
	var angle: float = _defender.facing.signed_angle_to(wanted, Vector3.UP)
	_defender.facing = _defender.facing.rotated(Vector3.UP, clampf(angle, -limit, limit)).normalized()


## How much of the step forward fits before an enemy comes too close.
func _free_way(length: float, moved: Vector3) -> float:
	var free: float = length
	for obstacle: Vector3 in obstacles:
		var offset: Vector3 = obstacle - moved
		offset.y = 0.0
		var ahead: float = offset.dot(_defender.facing)
		var aside: float = (offset - _defender.facing * ahead).length()
		if ahead > 0.0 and aside < _rules.step_stop_distance:
			free = minf(free, ahead - sqrt(_rules.step_stop_distance ** 2 - aside ** 2))
	return maxf(0.0, free)


func _on_started(action: CombatAction) -> void:
	if not action.travels_throughout:
		return
	if wish.is_zero_approx():
		_roll_direction = -_defender.facing
		return
	_roll_direction = wish.normalized()
	if target.is_zero_approx():
		_defender.facing = _roll_direction


## The direction of the running or last roll.
func roll_direction() -> Vector3:
	return _roll_direction

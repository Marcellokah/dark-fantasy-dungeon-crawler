class_name StrikeTracker
extends RefCounted
## Decides whom the strikes of one character reach. Every strike hits a target at most once.
## In each physics step, first ask lands() for every target, then call end_step(), at the latest
## before the runner advances again.

## Rounding must not decide at exactly the limit.
const SLACK: float = 0.001

var _runner: ActionRunner
## The instance ids of everyone the strike has reached.
var _hit: Dictionary[int, bool] = {}
var _number: int = 0
var _closed: bool = true


func _init(runner: ActionRunner) -> void:
	_runner = runner


## The strike that can hit in this step, or null. It also counts in the step in which it ended.
func current() -> CombatAction:
	if _runner.paused or _runner.strike == null or _runner.strike.damage <= 0.0:
		return null
	if _runner.strike_number != _number:
		_number = _runner.strike_number
		_hit.clear()
		_closed = false
	return null if _closed else _runner.strike


## The offset points from the attacker to the target. A sure strike ignores distance and direction.
func lands(target: Object, facing: Vector3, offset: Vector3, sure: bool = false) -> bool:
	var strike: CombatAction = current()
	if strike == null or _hit.has(target.get_instance_id()):
		return false
	if not sure and not is_within(facing, offset, strike.reach, strike.arc * 0.5):
		return false
	_hit[target.get_instance_id()] = true
	return true


func end_step() -> void:
	if current() != null and not _runner.is_striking():
		_closed = true


## Height does not matter. The angle is the largest difference to either side, in degrees.
static func is_within(facing: Vector3, offset: Vector3, distance: float, angle: float) -> bool:
	var flat_offset: Vector2 = Vector2(offset.x, offset.z)
	if flat_offset.length() > distance + SLACK:
		return false
	var flat_facing: Vector2 = Vector2(facing.x, facing.z)
	return absf(rad_to_deg(flat_facing.angle_to(flat_offset))) <= angle + SLACK

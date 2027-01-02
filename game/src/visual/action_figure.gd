class_name ActionFigure
extends BlockFigure
## A figure whose movements follow the running action directly, so they always match its timing, even
## after tuning or while a hit freezes it. Between actions it stands, walks, staggers or falls.

@export_group("Movement")
## How fast a pose changes while no action runs.
@export_range(1.0, 60.0, 0.5) var settle_speed: float = 16.0
@export_range(1.0, 60.0, 0.5) var hurt_speed: float = 26.0
@export_range(1.0, 60.0, 0.5) var fall_speed: float = 7.0
## The share of the recovery in which the end of a strike is held.
@export_range(0.0, 0.9, 0.05) var follow_through: float = 0.35
## Two steps are this long.
@export_range(0.5, 5.0, 0.1, "suffix:m") var stride: float = 2.3
@export_range(0.0, 90.0, 1.0, "suffix:°") var leg_swing: float = 38.0
@export_range(0.0, 1.0, 0.01, "suffix:m") var bounce: float = 0.05
@export_range(0.5, 20.0, 0.1, "suffix:s") var breath_seconds: float = 3.6

## The pose in which the running action began.
var _from: Dictionary[StringName, Vector3] = {}
var _steps: float = 0.0
var _clock: float = 0.0


## Every action of this runner will begin from the pose shown at its start.
func follow(runner: ActionRunner) -> void:
	_from = shown_pose()
	runner.started.connect(func(_action: CombatAction) -> void: _from = shown_pose())


## From the start through the end of the windup and the end of the strike back to the rest.
func acting(runner: ActionRunner, windup: Dictionary[StringName, Vector3], strike: Dictionary[StringName, Vector3],
		rest: Dictionary[StringName, Vector3]) -> Dictionary[StringName, Vector3]:
	var action: CombatAction = runner.current
	var time: float = runner.elapsed
	if time < action.windup:
		return blend(_from, windup, smoothstep(0.0, 0.8, time / action.windup))
	time -= action.windup
	if time < action.active:
		return blend(windup, strike, time / action.active)
	# Without a recovery the next strike goes on from here.
	if action.recovery <= 0.0:
		return strike
	time -= action.active
	return blend(strike, rest, smoothstep(follow_through, 1.0, time / action.recovery))


## The rest pose, breathing or walking. The velocity is in the world, at full_speed the steps are largest.
func stance(rest: Dictionary[StringName, Vector3], velocity: Vector3, full_speed: float, delta: float,
		arms_swing: bool = true) -> Dictionary[StringName, Vector3]:
	_clock += delta
	var pose: Dictionary[StringName, Vector3] = rest.duplicate()
	var local: Vector3 = velocity.rotated(Vector3.UP, -global_rotation.y)
	local.y = 0.0
	var pace: float = clampf(local.length() / full_speed, 0.0, 1.4)
	if pace < 0.05:
		pose[&"torso"] += Vector3(1.5 * sin(TAU * _clock / breath_seconds), 0.0, 0.0)
		return pose
	_steps = fmod(_steps + TAU * local.length() * delta / stride, TAU)
	var way: Vector3 = local.normalized()
	var swing: float = sin(_steps) * leg_swing * pace
	var sides: Dictionary[StringName, float] = {&"right": 1.0, &"left": -1.0}
	for side: StringName in sides:
		var forward: float = swing * sides[side]
		pose[StringName("leg_" + side)] = Vector3(-forward * way.z + 8.0, 0.0, forward * way.x * 0.6)
		pose[StringName("shin_" + side)] = Vector3(-18.0 - 40.0 * pace * maxf(0.0, cos(_steps) * sides[side]), 0.0, 0.0)
	pose[SHIFT] += Vector3.UP * bounce * pace * (absf(cos(_steps)) - 0.5)
	pose[&"torso"] += Vector3(9.0 * pace * way.z, swing * 0.25, 0.0)
	if arms_swing:
		pose[&"arm_right"] += Vector3(-swing * 0.5, 0.0, 0.0)
		pose[&"arm_left"] += Vector3(swing * 0.5, 0.0, 0.0)
	return pose

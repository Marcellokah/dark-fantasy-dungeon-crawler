class_name PaladinModel
extends BlockFigure
## The paladin with sword and shield. The running action drives the movements directly, so they
## always match its timing, even after tuning or while a hit freezes it.

## A foot reached the ground.
signal stepped

## The colors of steel, cloth, leather and gold.
@export var look: MenuLook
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

var _player: Player = null
var _from: Dictionary[StringName, Vector3] = {}
var _steps: float = 0.0
var _clock: float = 0.0


func _ready() -> void:
	var painter: SurfacePainter = SurfacePainter.new(look)
	add_paint(&"steel", painter.blotches(look.steel), 0.55)
	add_paint(&"cloth", painter.blotches(look.cloth))
	add_paint(&"leather", painter.blotches(look.leather))
	add_paint(&"gold", painter.blotches(look.gold), 0.55)
	_build_joints()
	_build_body()
	_build_limbs()
	_build_weapons()
	merge_blocks()
	show_pose(PaladinPoses.STAND)


func show_player(player: Player) -> void:
	_player = player
	_from = shown_pose()
	_player.runner.started.connect(func(_action: CombatAction) -> void: _from = shown_pose())


func _process(delta: float) -> void:
	if _player != null and not _player.runner.paused:
		update(delta)


func update(delta: float) -> void:
	_clock += delta
	var runner: ActionRunner = _player.runner
	if _player.is_dead():
		settle(PaladinPoses.DEAD, fall_speed, delta)
	elif runner.is_staggered():
		settle(PaladinPoses.HURT, hurt_speed, delta)
	elif runner.current == null:
		settle(_stance(delta), settle_speed, delta)
	elif runner.current.travels_throughout:
		show_pose(_rolling(runner.elapsed / runner.current.duration()))
	else:
		show_pose(_acting(runner))


func _acting(runner: ActionRunner) -> Dictionary[StringName, Vector3]:
	var action: CombatAction = runner.current
	var windup: Dictionary[StringName, Vector3] = PaladinPoses.windup(action.id)
	var strike: Dictionary[StringName, Vector3] = PaladinPoses.strike(action.id)
	var time: float = runner.elapsed
	if time < action.windup:
		return blend(_from, windup, smoothstep(0.0, 0.8, time / action.windup))
	time -= action.windup
	if time < action.active:
		return blend(windup, strike, time / action.active)
	time -= action.active
	return blend(strike, _resting_pose(), smoothstep(follow_through, 1.0, time / action.recovery))


## One turn over the ground in the direction of the roll, curled up in between.
func _rolling(share: float) -> Dictionary[StringName, Vector3]:
	var curl: float = smoothstep(0.0, 0.2, share) * (1.0 - smoothstep(0.7, 1.0, share))
	var ends: Dictionary[StringName, Vector3] = _from if share < 0.5 else PaladinPoses.STAND
	var pose: Dictionary[StringName, Vector3] = blend(ends, PaladinPoses.TUCK, curl)
	var way: Vector3 = _player.motion.roll_direction().rotated(Vector3.UP, -_player.global_rotation.y)
	# To the right of the way, whichever way the paladin looks.
	var axis: Vector3 = way.cross(Vector3.UP).normalized()
	var turned: Basis = Basis(axis, -TAU * smoothstep(0.05, 0.9, share))
	pose[&"hips"] = _degrees(turned)
	pose[&"sword"] = _degrees(_sword_along(axis, turned, pose, curl))
	# The ends may stand a little above or below the ground, so the way there must not jump.
	var ground: float = lowest_point(ends, [&"sword"]) * (1.0 - smoothstep(0.0, 0.15, minf(share, 1.0 - share)))
	pose[SHIFT] += Vector3.UP * (ground - lowest_point(pose, [&"sword"]))
	return pose


## Along the axis of the roll, across or beside the body, the blade never points at the ground.
func _sword_along(axis: Vector3, turned: Basis, pose: Dictionary[StringName, Vector3], share: float) -> Basis:
	# To the left or back, where the body is, because the right hand holds it in front.
	var blade: Vector3 = axis if axis.dot(Vector3(-1.0, 0.0, 0.6)) > 0.0 else -axis
	var forearm: Basis = joint_places(pose)[&"forearm_right"].basis
	var along: Basis = forearm.inverse() * turned * Basis.looking_at(blade)
	var angles: Vector3 = pose[&"sword"] * (PI / 180.0)
	return Basis(Basis.from_euler(angles).get_rotation_quaternion().slerp(along.get_rotation_quaternion(), share))


func _resting_pose() -> Dictionary[StringName, Vector3]:
	return PaladinPoses.BLOCK if _player.stamina.shield_held and _player.stamina.current > 0.0 else PaladinPoses.STAND


func _stance(delta: float) -> Dictionary[StringName, Vector3]:
	var pose: Dictionary[StringName, Vector3] = _resting_pose().duplicate()
	var local: Vector3 = _player.velocity.rotated(Vector3.UP, -_player.global_rotation.y)
	local.y = 0.0
	var pace: float = clampf(local.length() / _player.movement_rules.run_speed, 0.0, 1.4)
	if pace < 0.05:
		pose[&"torso"] += Vector3(1.5 * sin(TAU * _clock / breath_seconds), 0.0, 0.0)
		return pose
	var before: float = _steps
	_steps += TAU * local.length() * delta / stride
	# A foot is down when the legs are farthest apart, twice in every turn.
	if floori(before / PI - 0.5) != floori(_steps / PI - 0.5):
		stepped.emit()
	_steps = fmod(_steps, TAU)
	var way: Vector3 = local.normalized()
	var swing: float = sin(_steps) * leg_swing * pace
	var sides: Dictionary[StringName, float] = {&"right": 1.0, &"left": -1.0}
	for side: StringName in sides:
		var forward: float = swing * sides[side]
		pose[StringName("leg_" + side)] = Vector3(-forward * way.z + 8.0, 0.0, forward * way.x * 0.6)
		pose[StringName("shin_" + side)] = Vector3(-18.0 - 40.0 * pace * maxf(0.0, cos(_steps) * sides[side]), 0.0, 0.0)
	pose[SHIFT] += Vector3.UP * bounce * pace * (absf(cos(_steps)) - 0.5)
	pose[&"torso"] += Vector3(9.0 * pace * way.z, swing * 0.25, 0.0)
	if not _player.stamina.is_shield_up():
		pose[&"arm_right"] += Vector3(-swing * 0.5, 0.0, 0.0)
		pose[&"arm_left"] += Vector3(swing * 0.5, 0.0, 0.0)
	return pose


static func _degrees(turned: Basis) -> Vector3:
	var angles: Vector3 = turned.get_euler()
	return Vector3(rad_to_deg(angles.x), rad_to_deg(angles.y), rad_to_deg(angles.z))


func _build_joints() -> void:
	add_joint(&"hips", Vector3(0, 0.86, 0))
	add_joint(&"torso", Vector3(0, 0.04, 0), &"hips")
	add_joint(&"head", Vector3(0, 0.55, 0), &"torso")
	for side: StringName in [&"right", &"left"]:
		var x: float = 1.0 if side == &"right" else -1.0
		add_joint(StringName("arm_" + side), Vector3(x * 0.31, 0.44, 0), &"torso")
		add_joint(StringName("forearm_" + side), Vector3(0, -0.27, 0), StringName("arm_" + side))
		add_joint(StringName("leg_" + side), Vector3(x * 0.125, -0.02, 0), &"hips")
		add_joint(StringName("shin_" + side), Vector3(0, -0.42, 0), StringName("leg_" + side))
	add_joint(&"sword", Vector3(0, -0.3, 0), &"forearm_right")
	add_joint(&"shield", Vector3(-0.11, -0.2, 0), &"forearm_left")


func _build_body() -> void:
	add_block(&"hips", &"leather", Vector3(0.38, 0.19, 0.25), Vector3(0, 0, 0))
	add_block(&"hips", &"cloth", Vector3(0.19, 0.38, 0.03), Vector3(0, -0.2, -0.14))
	add_block(&"hips", &"cloth", Vector3(0.25, 0.38, 0.03), Vector3(0, -0.2, 0.14), 0.8)
	add_block(&"torso", &"steel", Vector3(0.44, 0.44, 0.28), Vector3(0, 0.28, 0), 0.9)
	add_block(&"torso", &"steel", Vector3(0.34, 0.25, 0.06), Vector3(0, 0.34, -0.16))
	add_block(&"torso", &"cloth", Vector3(0.13, 0.41, 0.03), Vector3(0, 0.26, -0.2))
	add_block(&"torso", &"leather", Vector3(0.4, 0.06, 0.3), Vector3(0, 0.07, 0), 0.8)
	add_block(&"torso", &"steel", Vector3(0.28, 0.09, 0.28), Vector3(0, 0.53, 0), 0.7)
	add_block(&"torso", &"cloth", Vector3(0.47, 0.31, 0.06), Vector3(0, 0.38, 0.17))
	add_block(&"torso", &"cloth", Vector3(0.53, 0.44, 0.06), Vector3(0, 0.03, 0.2), 0.85)
	add_block(&"head", &"steel", Vector3(0.34, 0.34, 0.34), Vector3(0, 0.18, 0))
	add_block(&"head", &"steel", Vector3(0.38, 0.06, 0.38), Vector3(0, 0.29, 0), 0.8)
	add_block(&"head", &"leather", Vector3(0.28, 0.06, 0.03), Vector3(0, 0.2, -0.165), 0.12)
	add_block(&"head", &"gold", Vector3(0.05, 0.22, 0.04), Vector3(0, 0.1, -0.17))
	add_block(&"head", &"cloth", Vector3(0.06, 0.13, 0.34), Vector3(0, 0.4, 0.02))
	add_block(&"head", &"cloth", Vector3(0.06, 0.25, 0.09), Vector3(0, 0.29, 0.21), 0.9)


func _build_limbs() -> void:
	for side: StringName in [&"right", &"left"]:
		var x: float = 1.0 if side == &"right" else -1.0
		var arm: StringName = StringName("arm_" + side)
		var forearm: StringName = StringName("forearm_" + side)
		var leg: StringName = StringName("leg_" + side)
		var shin: StringName = StringName("shin_" + side)
		add_block(arm, &"steel", Vector3(0.22, 0.16, 0.31), Vector3(x * 0.02, 0.05, 0))
		add_block(arm, &"gold", Vector3(0.23, 0.03, 0.33), Vector3(x * 0.02, -0.04, 0))
		add_block(arm, &"cloth", Vector3(0.15, 0.28, 0.16), Vector3(0, -0.14, 0), 0.9)
		add_block(forearm, &"steel", Vector3(0.17, 0.25, 0.17), Vector3(0, -0.11, 0), 0.95)
		add_block(forearm, &"leather", Vector3(0.12, 0.11, 0.13), Vector3(0, -0.29, 0))
		add_block(leg, &"cloth", Vector3(0.18, 0.41, 0.19), Vector3(0, -0.2, 0), 0.75)
		add_block(leg, &"steel", Vector3(0.19, 0.16, 0.06), Vector3(0, -0.4, -0.1))
		add_block(shin, &"steel", Vector3(0.18, 0.34, 0.19), Vector3(0, -0.19, 0), 0.9)
		add_block(shin, &"steel", Vector3(0.18, 0.09, 0.31), Vector3(0, -0.375, -0.05), 0.65)


func _build_weapons() -> void:
	add_block(&"sword", &"leather", Vector3(0.05, 0.05, 0.22), Vector3(0, 0, 0))
	add_block(&"sword", &"gold", Vector3(0.09, 0.09, 0.09), Vector3(0, 0, 0.14))
	add_block(&"sword", &"gold", Vector3(0.06, 0.34, 0.06), Vector3(0, 0, -0.13))
	add_block(&"sword", &"steel", Vector3(0.03, 0.09, 0.94), Vector3(0, 0, -0.62), 1.3)
	add_block(&"sword", &"steel", Vector3(0.03, 0.05, 0.06), Vector3(0, 0, -1.12), 1.3)
	add_block(&"shield", &"steel", Vector3(0.05, 0.6, 0.47), Vector3(0, 0, 0), 0.8)
	add_block(&"shield", &"cloth", Vector3(0.06, 0.5, 0.37), Vector3(-0.01, 0, 0))
	add_block(&"shield", &"gold", Vector3(0.07, 0.44, 0.06), Vector3(-0.015, 0, 0))
	add_block(&"shield", &"gold", Vector3(0.07, 0.06, 0.31), Vector3(-0.015, 0.06, 0))

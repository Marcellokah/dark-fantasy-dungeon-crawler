extends GdUnitTestSuite
## The attacks have to be easy to tell apart and match the timing of the rules.

const SCENE: PackedScene = preload("res://scenes/combat/skeleton_swordsman.tscn")
const TIP: Vector3 = Vector3(0, 0, -1.1)
const BODY: Array[StringName] = [
	&"hips", &"torso", &"head", &"arm_right", &"forearm_right", &"arm_left", &"forearm_left",
	&"leg_right", &"shin_right", &"leg_left", &"shin_left",
]

var _enemy: Enemy
var _model: SkeletonModel


func before_test() -> void:
	_enemy = auto_free(SCENE.instantiate())
	add_child(_enemy)
	_enemy.set_physics_process(false)
	_model = _enemy.model
	_model.set_process(false)
	# The brain expects an attack when a strike ends.
	_enemy.brain.attack = _enemy.rules.attacks[1]


func _strikes() -> Array[CombatAction]:
	var all: Array[CombatAction] = []
	for attack: EnemyAttack in _enemy.rules.attacks:
		all.append_array(attack.strikes)
	return all


func _run(seconds: float) -> void:
	for i: int in roundi(seconds * 1000):
		_enemy.brain.runner.advance(0.001)
		_model.update(0.001)


func _tip() -> Vector3:
	return _model.joint_node(&"sword").global_transform * TIP


## In degrees and, for the shift, in meters.
func _assert_shows(pose: Dictionary[StringName, Vector3], tolerance: float) -> void:
	for joint: StringName in pose:
		assert_vector(_model.shown_pose()[joint]).is_equal_approx(pose[joint], Vector3.ONE * tolerance)


func test_every_strike_looks_different_before_it_hits() -> void:
	var tips: Array[Vector3] = []
	for strike: CombatAction in _strikes():
		_model.show_pose(SkeletonPoses.windup(strike.id))
		tips.append(_tip())
	assert_int(tips.size()).is_equal(4)
	for i: int in tips.size():
		for j: int in i:
			assert_float(tips[i].distance_to(tips[j])).is_greater(0.5)


func test_the_sword_moves_through_the_front_while_it_hits() -> void:
	for strike: CombatAction in _strikes():
		_enemy.brain.runner.interrupt()
		_enemy.brain.runner.request(strike)
		_run(strike.windup)
		var before: Vector3 = _tip()
		var furthest: float = 0.0
		for i: int in roundi(strike.active * 1000) - 1:
			_run(0.001)
			furthest = maxf(furthest, -_tip().z)
		assert_float(furthest).is_greater(1.2)
		assert_float(_tip().distance_to(before)).is_greater(0.8)


func test_the_blade_waits_until_the_windup_is_over() -> void:
	for strike: CombatAction in _strikes():
		_enemy.brain.runner.interrupt()
		_enemy.brain.runner.request(strike)
		_run(strike.windup * 0.9)
		var raised: Vector3 = _tip()
		_run(strike.windup * 0.1)
		assert_float(_tip().distance_to(raised)).is_less(0.1)


func test_every_pose_stands_on_the_ground() -> void:
	var poses: Array[Dictionary] = [SkeletonPoses.STAND, SkeletonPoses.HURT, SkeletonPoses.DEFENCELESS, SkeletonPoses.DEAD]
	for strike: CombatAction in _strikes():
		poses.append(SkeletonPoses.windup(strike.id))
		poses.append(SkeletonPoses.strike(strike.id))
	for pose: Dictionary[StringName, Vector3] in poses:
		assert_float(_model.lowest_point(pose, [&"sword"])).is_between(-0.05, 0.05)
		assert_float(_model.lowest_point(pose)).is_greater(-0.1)


func test_a_dead_one_falls_even_out_of_a_stagger() -> void:
	_enemy.brain.receive(40.0)
	assert_bool(_enemy.brain.runner.is_staggered()).is_true()
	_enemy.brain.receive(40.0)
	_run(1.5)
	assert_float(_model.joint_node(&"head").global_position.y).is_less(0.4)


func test_staggered_defenceless_and_standing_differ() -> void:
	_run(0.5)
	var heights: Array[float] = [_model.joint_node(&"head").global_position.y]
	_enemy.brain.receive(40.0)
	_run(0.5)
	var hurt: Vector3 = _tip()
	_enemy.brain.runner.recover()
	_enemy.brain.make_defenceless()
	_run(0.5)
	heights.append(_model.joint_node(&"head").global_position.y)
	assert_float(heights[0] - heights[1]).is_greater(0.25)
	assert_float(_tip().distance_to(hurt)).is_greater(0.3)


func test_legs_swing_while_walking() -> void:
	_enemy.brain.velocity = Vector3.FORWARD * 2.5
	var highest: float = -INF
	var lowest: float = INF
	for i: int in 100:
		_model.update(0.01)
		highest = maxf(highest, _model.joint_node(&"leg_right").rotation_degrees.x)
		lowest = minf(lowest, _model.joint_node(&"leg_right").rotation_degrees.x)
	assert_float(highest - lowest).is_greater(30.0)


func test_a_hit_freezes_the_model_in_real_frames() -> void:
	_model.set_process(true)
	_enemy.brain.runner.request(_strikes()[0])
	_enemy.brain.runner.advance(0.2)
	await get_tree().process_frame
	_enemy.brain.runner.paused = true
	var before: Vector3 = _tip()
	_enemy.brain.runner.elapsed += 0.2
	await get_tree().process_frame
	await get_tree().process_frame
	assert_vector(_tip()).is_equal(before)


func test_a_strike_begins_from_the_pose_shown_at_its_start() -> void:
	_enemy.brain.runner.request(_strikes()[0])
	_run(0.3)
	_enemy.brain.runner.interrupt()
	var before: Vector3 = _tip()
	_enemy.brain.runner.request(_strikes()[3])
	_run(0.002)
	assert_float(_tip().distance_to(before)).is_less(0.02)


func test_every_strike_goes_through_its_own_poses_in_order() -> void:
	for strike: CombatAction in _strikes():
		_enemy.brain.runner.interrupt()
		_enemy.brain.runner.request(strike)
		_run(strike.windup)
		_assert_shows(SkeletonPoses.windup(strike.id), 2.5)
		# One step before the end, because the next strike may follow at once.
		_run(strike.active - 0.001)
		_assert_shows(SkeletonPoses.strike(strike.id), 2.5)
		if strike.recovery > 0.0:
			_run(strike.recovery)
			_assert_shows(SkeletonPoses.STAND, 2.5)
		_enemy.brain.runner.interrupt()
		_run(1.0)
		_assert_shows(SkeletonPoses.STAND, 2.5)


func test_a_strike_without_recovery_holds_its_last_pose() -> void:
	var strike: CombatAction = _enemy.rules.attacks[1].strikes[0]
	assert_float(strike.recovery).is_equal(0.0)
	_enemy.brain.runner.request(strike)
	# Adding up steps may end a hair after the strike.
	for late: float in [0.0, 0.00005]:
		_enemy.brain.runner.elapsed = strike.duration() + late
		_model.update(0.0)
		_assert_shows(SkeletonPoses.strike(strike.id), 0.01)


func test_every_part_of_the_dead_lies_on_the_ground() -> void:
	var places: Dictionary[StringName, Transform3D] = _model.joint_places(SkeletonPoses.DEAD)
	for part: StringName in BODY:
		var others: Array[StringName] = [&"sword"]
		others.append_array(BODY.filter(func(other: StringName) -> bool: return other != part))
		var lowest: float = _model.lowest_point(SkeletonPoses.DEAD, others)
		assert_float(lowest).override_failure_message(
				"%s: its lowest point is at %.3f m" % [part, lowest]).is_between(-0.005, 0.05)
		# No part stands upright with only its end on the ground.
		var begin: float = places[part].origin.y
		assert_float(begin).override_failure_message("%s: begins at %.3f m" % [part, begin]).is_less(0.2)
	assert_float(_model.lowest_point(SkeletonPoses.DEAD)).is_between(-0.005, 0.05)
	# The middle of the hands and feet: they do not stick up either.
	for side: String in ["right", "left"]:
		var hand: Vector3 = places[StringName("forearm_" + side)] * Vector3(0, -0.31, 0)
		var foot: Vector3 = places[StringName("shin_" + side)] * Vector3(0, -0.39, -0.06)
		assert_float(hand.y).is_less(0.1)
		assert_float(foot.y).is_less(0.1)


func test_steps_follow_the_way_it_looks() -> void:
	# It looks to the left of the world: the first way is straight ahead, the second sideways.
	_enemy.rotation_degrees.y = 90.0
	for ahead: bool in [true, false]:
		_enemy.brain.velocity = (Vector3.LEFT if ahead else Vector3.FORWARD) * 2.5
		var swings: Array[float] = []
		var spreads: Array[float] = []
		var leans: Array[float] = []
		for i: int in 200:
			_model.update(0.01)
			# Until it settles into the walk.
			if i < 50:
				continue
			swings.append(_model.joint_node(&"leg_right").rotation_degrees.x)
			spreads.append(_model.joint_node(&"leg_right").rotation_degrees.z)
			leans.append(_model.joint_node(&"torso").rotation_degrees.x)
		var swing: float = swings.max() - swings.min()
		var spread: float = spreads.max() - spreads.min()
		if ahead:
			assert_float(swing).is_greater(30.0)
			assert_float(spread).is_less(2.0)
			# Leans into the walk, not away from it.
			assert_float(leans.max()).is_less(SkeletonPoses.STAND[&"torso"].x - 5.0)
		else:
			assert_float(swing).is_less(2.0)
			assert_float(spread).is_greater(15.0)

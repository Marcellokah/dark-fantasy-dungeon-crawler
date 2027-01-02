extends GdUnitTestSuite
## The attacks have to be easy to tell apart and match the timing of the rules.

const SCENE: PackedScene = preload("res://scenes/combat/skeleton_swordsman.tscn")
const TIP: Vector3 = Vector3(0, 0, -1.1)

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

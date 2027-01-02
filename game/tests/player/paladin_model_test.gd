extends GdUnitTestSuite
## The movements have to be easy to tell apart and match the timing of the actions.

const SCENE: PackedScene = preload("res://scenes/combat/paladin.tscn")
const MOVES: WeaponMoves = preload("res://src/combat/sword_and_shield.tres")
const ROLL: CombatAction = preload("res://src/combat/actions/roll.tres")
const PARRY: CombatAction = preload("res://src/combat/actions/parry.tres")
const TIP: Vector3 = Vector3(0, 0, -1.15)

var _player: Player
var _model: PaladinModel


func before_test() -> void:
	_player = auto_free(SCENE.instantiate())
	add_child(_player)
	_player.set_physics_process(false)
	_model = _player.model
	_model.set_process(false)


func _run(seconds: float) -> void:
	for i: int in roundi(seconds * 100):
		_player.motion.advance(0.01)
		_model.update(0.01)


func _tip() -> Vector3:
	return _model.joint_node(&"sword").global_transform * TIP


func _lowest() -> float:
	var lowest: float = INF
	for mesh: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		if mesh.get_parent() != _model.joint_node(&"sword"):
			lowest = minf(lowest, (mesh.global_transform * mesh.get_aabb()).position.y)
	return lowest


## The lowest corner of the blocks themselves, of the sword or of everything else.
func _lowest_corner(of_sword: bool) -> float:
	var lowest: float = INF
	for mesh: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		if (mesh.get_parent() == _model.joint_node(&"sword")) != of_sword:
			continue
		for corner: Vector3 in mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
			lowest = minf(lowest, (mesh.global_transform * corner).y)
	return lowest


func _turn_the_parent() -> void:
	var parent: Node3D = auto_free(Node3D.new())
	parent.rotation_degrees.y = 90.0
	add_child(parent)
	_player.reparent(parent, false)
	_player.defender.facing = Vector3.LEFT


func test_every_action_has_poses() -> void:
	for action: CombatAction in MOVES.lights + [MOVES.heavy, MOVES.riposte, PARRY] as Array[CombatAction]:
		assert_bool(PaladinPoses.ACTIONS.has(action.id)).is_true()


func test_actions_look_different_before_they_hit() -> void:
	var tips: Array[Vector3] = []
	for action: CombatAction in MOVES.lights + [MOVES.heavy, MOVES.riposte] as Array[CombatAction]:
		_model.show_pose(PaladinPoses.windup(action.id))
		tips.append(_tip())
	for i: int in tips.size():
		for j: int in i:
			assert_float(tips[i].distance_to(tips[j])).is_greater(0.5)


func test_the_sword_sweeps_through_the_front_while_it_hits() -> void:
	for action: CombatAction in MOVES.lights + [MOVES.heavy, MOVES.riposte] as Array[CombatAction]:
		_player.runner.interrupt()
		_player.runner.request(action)
		_run(action.windup)
		var before: Vector3 = _tip()
		var furthest: float = 0.0
		for i: int in roundi(action.active * 100):
			_run(0.01)
			furthest = maxf(furthest, -_player.to_local(_tip()).z)
		assert_float(furthest).is_greater(1.2)
		assert_float(_tip().distance_to(before)).is_greater(0.8)


func test_the_feet_stay_near_the_ground() -> void:
	for pose: Dictionary[StringName, Vector3] in [PaladinPoses.STAND, PaladinPoses.BLOCK, PaladinPoses.HURT, PaladinPoses.DEAD] as Array[Dictionary]:
		_model.show_pose(pose)
		assert_float(_lowest()).is_between(-0.05, 0.05)
	for id: StringName in PaladinPoses.ACTIONS:
		for pose: Dictionary[StringName, Vector3] in [PaladinPoses.windup(id), PaladinPoses.strike(id)] as Array[Dictionary]:
			_model.show_pose(pose)
			assert_float(_lowest()).is_between(-0.05, 0.05)


func test_a_raised_shield_covers_the_front() -> void:
	_player.stamina.shield_held = true
	_run(0.5)
	var shield: Node3D = _model.joint_node(&"shield")
	assert_float(_player.to_local(shield.global_position).z).is_less(-0.25)
	# The painted side.
	assert_float((-shield.global_basis.x).dot(-_player.global_basis.z)).is_greater(0.8)


func test_turns_over_in_the_direction_of_the_roll(wish: Vector3, test_parameters: Array = [
	[Vector3.FORWARD], [Vector3.RIGHT], [Vector3.ZERO],
]) -> void:
	_player.motion.wish = wish
	_player.motion.target = Vector3.FORWARD * 9.0
	_player.runner.request(ROLL)
	_run(0.2)
	var up: Vector3 = _model.joint_node(&"hips").global_basis.y
	assert_float(up.dot(_player.motion.roll_direction())).is_greater(0.5)
	_run(0.44)
	assert_float(_model.joint_node(&"hips").global_basis.y.y).is_greater(0.9)


func test_falls_when_dead() -> void:
	_player.health.hit(500.0)
	_run(1.5)
	assert_float(_model.joint_node(&"head").global_position.y).is_less(0.5)


func test_legs_swing_while_running() -> void:
	_player.velocity = Vector3.FORWARD * 4.5
	var highest: float = -INF
	var lowest: float = INF
	for i: int in 100:
		_model.update(0.01)
		var swing: float = _model.joint_node(&"leg_right").rotation_degrees.x
		highest = maxf(highest, swing)
		lowest = minf(lowest, swing)
		assert_float(_lowest()).is_between(-0.08, 0.1)
	assert_float(highest - lowest).is_greater(40.0)


func test_a_hit_freezes_the_movement() -> void:
	_player.runner.request(MOVES.heavy)
	_run(0.3)
	_player.runner.paused = true
	var before: Vector3 = _tip()
	_run(0.1)
	assert_vector(_tip()).is_equal_approx(before, Vector3.ONE * 0.001)


func test_rolls_over_the_ground(wish: Vector3, locked: bool, shield: bool, test_parameters: Array = [
	[Vector3.FORWARD, false, false], [Vector3.FORWARD, true, true], [Vector3.RIGHT, true, false],
	[Vector3.LEFT, true, false], [Vector3.BACK, true, false], [Vector3.ZERO, false, true],
	[Vector3(1, 0, -1), true, false], [Vector3(-1, 0, -1), true, false],
	[Vector3(1, 0, 1), true, true], [Vector3(-1, 0, 1), true, false],
]) -> void:
	_player.stamina.shield_held = shield
	_run(0.5)
	_player.motion.wish = wish.normalized()
	if locked:
		_player.motion.target = Vector3.FORWARD * 9.0
	_player.runner.request(ROLL)
	var hips: Node3D = _model.joint_node(&"hips")
	var body: Array[float] = []
	var sword: Array[float] = []
	var jump: float = 0.0
	# A little longer than the roll, to see how it ends. In small steps only a real jump is long.
	for i: int in 750:
		var before: float = hips.global_position.y
		_player.motion.advance(0.001)
		_model.update(0.001)
		jump = maxf(jump, absf(hips.global_position.y - before))
		if i % 10 == 0:
			body.append(_lowest_corner(false))
			sword.append(_lowest_corner(true))
	assert_float(body.min()).is_greater(-0.08)
	assert_float(body.max()).is_less(0.08)
	assert_float(sword.min()).is_greater(-0.15)
	assert_float(jump).is_less(0.02)


func test_rolls_and_runs_the_right_way_under_a_turned_parent() -> void:
	_turn_the_parent()
	_player.velocity = Vector3.LEFT * 4.5
	var swings: Array[float] = []
	for i: int in 100:
		_model.update(0.01)
		swings.append(_model.joint_node(&"leg_right").rotation_degrees.x)
	assert_float(swings.max() - swings.min()).is_greater(40.0)
	_player.motion.wish = Vector3.LEFT
	_player.runner.request(ROLL)
	_run(0.2)
	assert_float(_model.joint_node(&"hips").global_basis.y.dot(Vector3.LEFT)).is_greater(0.5)


func test_staggers_visibly_when_hurt() -> void:
	_player.defender.receive(10.0, Vector3.FORWARD)
	_run(0.3)
	for joint: StringName in [&"torso", &"arm_right", &"arm_left"]:
		assert_vector(_model.shown_pose()[joint]).is_equal_approx(PaladinPoses.HURT[joint], Vector3.ONE)


func test_a_hit_freezes_the_model_in_real_frames() -> void:
	_player.stamina.shield_held = true
	_player.runner.paused = true
	_model.set_process(true)
	var before: Dictionary[StringName, Vector3] = _model.shown_pose().duplicate()
	for i: int in 5:
		await get_tree().process_frame
	assert_dict(_model.shown_pose()).is_equal(before)
	_player.runner.paused = false
	for i: int in 5:
		await get_tree().process_frame
	assert_dict(_model.shown_pose()).is_not_equal(before)

extends GdUnitTestSuite
## The skeleton in the world against the paladin. Criterion 15 of docs/specs/005-combat.md.

const SCENE: PackedScene = preload("res://scenes/combat/skeleton_swordsman.tscn")
const PLAYER: PackedScene = preload("res://scenes/combat/paladin.tscn")
## Game time runs this much faster, in steps of the usual length.
const HURRY: int = 8

var _world: Node3D
var _player: Player
var _enemy: Enemy


func before_test() -> void:
	_world = auto_free(Node3D.new())
	add_child(_world)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(80, 1, 80)
	var floor_body: StaticBody3D = StaticBody3D.new()
	floor_body.add_child(shape)
	floor_body.position.y = -0.5
	_world.add_child(floor_body)
	_player = PLAYER.instantiate()
	_world.add_child(_player)


func after_test() -> void:
	Input.action_release(&"move_forward")
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	await get_tree().process_frame
	await get_tree().process_frame


func _add_enemy(at: Vector3, only_attack: StringName = &"") -> void:
	_enemy = SCENE.instantiate()
	if only_attack != &"":
		_enemy.rules = _enemy.rules.duplicate()
		_enemy.rules.attacks = _enemy.rules.attacks.filter(func(attack: EnemyAttack) -> bool: return attack.id == only_attack)
	_enemy.random.seed = 5
	# Before it enters, otherwise it pushes the player away from where it appears.
	_enemy.position = at
	_enemy.rotation_degrees.y = 180.0
	_world.add_child(_enemy)
	_enemy.fight(_player)


func _hurry() -> void:
	Engine.physics_ticks_per_second = 60 * HURRY
	Engine.time_scale = HURRY


func _wait(steps: int) -> void:
	for i: int in steps:
		await get_tree().physics_frame


func test_a_player_who_does_nothing_dies(only_attack: StringName, hits: int, test_parameters: Array = [
	[&"quick", 7], [&"heavy", 4], [&"", 0],
]) -> void:
	var losses: Array[int] = [0]
	_add_enemy(Vector3(0, 0, -6), only_attack)
	_player.health.changed.connect(func() -> void: losses[0] += 1)
	_hurry()
	var steps: int = 0
	while not _player.is_dead() and steps < 60 * 60:
		await _wait(1)
		steps += 1
	assert_bool(_player.is_dead()).is_true()
	if hits > 0:
		assert_int(losses[0]).is_equal(hits)


func test_walks_up_and_stops_in_front() -> void:
	_add_enemy(Vector3(0, 0, -6))
	await _wait(60)
	assert_float(_enemy.global_position.z).is_equal_approx(-3.5, 0.15)
	_hurry()
	await _wait(120)
	assert_float(_enemy.global_position.z).is_between(-2.25, -2.0)


func test_ignores_a_player_too_far_away() -> void:
	_add_enemy(Vector3(0, 0, -13))
	await _wait(20)
	assert_float(_enemy.global_position.z).is_equal_approx(-13.0, 0.01)


func test_turns_towards_the_player() -> void:
	_add_enemy(Vector3(0, 0, -6))
	_enemy.rotation_degrees.y = 90.0
	await _wait(60)
	assert_float((-_enemy.global_basis.z).dot(Vector3.BACK)).is_greater(0.99)


func test_both_sides_hurt_each_other() -> void:
	_add_enemy(Vector3(0, 0, -2))
	_player.attacks.light()
	await _wait(40)
	assert_int(_enemy.brain.health.current).is_equal(60)


func test_dies_once_and_leaves_the_way_free() -> void:
	_add_enemy(Vector3(0, 0, -6))
	var deaths: Array[int] = [0]
	_enemy.died.connect(func() -> void: deaths[0] += 1)
	_enemy.brain.receive(80.0)
	_enemy.brain.receive(10.0)
	var start: Vector3 = _enemy.global_position
	await _wait(20)
	assert_int(deaths[0]).is_equal(1)
	assert_bool(_enemy.is_dead()).is_true()
	assert_int(_enemy.collision_layer).is_equal(0)
	assert_float(Player.flat(_enemy.global_position - start).length()).is_less(0.01)


func test_lets_a_dead_player_lie() -> void:
	_add_enemy(Vector3(0, 0, -6))
	await _wait(10)
	_player.health.hit(500.0)
	await _wait(2)
	var start: Vector3 = _enemy.global_position
	await _wait(30)
	assert_vector(_enemy.global_position).is_equal_approx(start, Vector3.ONE * 0.01)
	assert_vector(_enemy.brain.velocity).is_equal(Vector3.ZERO)


func test_fits_the_rules_of_the_scene() -> void:
	_add_enemy(Vector3(0, 0, -6))
	assert_int(_enemy.collision_layer).is_equal(2)
	# Hits are settled at the end of the step, by the player.
	assert_int(_enemy.process_physics_priority).is_less(_player.process_physics_priority)


func test_the_remains_stay_where_they_fell_when_walked_through() -> void:
	_add_enemy(Vector3(0, 0, -3))
	_enemy.brain.receive(80.0)
	Input.action_press(&"move_forward")
	await _wait(90)
	# The player went all the way through.
	assert_float(_player.global_position.z).is_less(-4.0)
	# Neither pushed along nor fallen through the floor.
	assert_vector(_enemy.global_position).is_equal_approx(Vector3(0, 0, -3), Vector3.ONE * 0.02)


func test_a_living_one_does_not_push_the_remains() -> void:
	_add_enemy(Vector3(0, 0, -4))
	var remains: Enemy = _enemy
	remains.brain.receive(80.0)
	_add_enemy(Vector3(0, 0, -6))
	_hurry()
	await _wait(180)
	assert_float(_enemy.global_position.z).is_greater(-2.5)
	assert_vector(remains.global_position).is_equal_approx(Vector3(0, 0, -4), Vector3.ONE * 0.02)


func test_ends_the_begun_strike_when_the_player_dies() -> void:
	_add_enemy(Vector3(0, 0, -2), &"quick")
	var ended: Array[StringName] = []
	_enemy.brain.runner.finished.connect(func(action: CombatAction) -> void: ended.append(action.id))
	var steps: int = 0
	while not _enemy.brain.runner.is_busy() and steps < 60 * 5:
		await _wait(1)
		steps += 1
	assert_bool(_enemy.brain.runner.is_busy()).is_true()
	_player.health.hit(500.0)
	# The whole strike takes 1.32 seconds. Afterwards no other one begins.
	await _wait(200)
	assert_array(ended).is_equal([&"quick_slash"] as Array[StringName])
	assert_bool(_enemy.brain.runner.is_busy()).is_false()


func test_falls_to_the_floor() -> void:
	_add_enemy(Vector3(0, 3, -13))
	await _wait(20)
	assert_float(_enemy.global_position.y).is_between(1.5, 2.9)
	await _wait(60)
	assert_float(_enemy.global_position.y).is_equal_approx(0.0, 0.02)
	assert_bool(_enemy.is_on_floor()).is_true()


func test_a_living_one_cannot_walk_through_the_player() -> void:
	_add_enemy(Vector3(0, 0, -3))
	_enemy.set_physics_process(false)
	await _wait(2)
	assert_bool(_enemy.test_move(_enemy.global_transform, Vector3.BACK * 2.0)).is_false()
	assert_bool(_enemy.test_move(_enemy.global_transform, Vector3.BACK * 3.0)).is_true()

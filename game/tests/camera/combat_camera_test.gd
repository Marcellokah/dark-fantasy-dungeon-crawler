extends GdUnitTestSuite
## Criteria 11, 12 and 38 of docs/specs/005-combat.md with real walls.

const SCENE: PackedScene = preload("res://scenes/combat/combat_camera.tscn")
const FRONT: Vector3 = Vector3.FORWARD

var _world: Node3D
var _camera: CombatCamera
var _player: Node3D
var _enemy: Node3D
var _changes: Array[Node3D] = []


func before_test() -> void:
	_world = auto_free(Node3D.new())
	add_child(_world)
	_player = _add_node(Vector3.ZERO)
	_enemy = _add_node(FRONT * 5.0)
	_camera = SCENE.instantiate()
	_world.add_child(_camera)
	# The tests advance it themselves.
	_camera.set_process(false)
	_camera.set_physics_process(false)
	_camera.enemies = [_enemy]
	_changes = []
	_camera.lock_changed.connect(func(target: Node3D) -> void: _changes.append(target))
	_camera.snap_behind(_player)


func _add_node(at: Vector3) -> Node3D:
	var node: Node3D = Node3D.new()
	_world.add_child(node)
	node.global_position = at
	return node


func _add_wall(at: Vector3, size: Vector3, layer: int = 1) -> StaticBody3D:
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	var wall: StaticBody3D = StaticBody3D.new()
	wall.collision_layer = layer
	wall.add_child(shape)
	_world.add_child(wall)
	wall.global_position = at
	await get_tree().physics_frame
	await get_tree().physics_frame
	return wall


func _run(seconds: float, fps: int = 60) -> void:
	for i: int in roundi(seconds * fps):
		_camera.update_lock(1.0 / fps)
		_camera.update_view(1.0 / fps)


func _press(action: StringName) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	_camera._unhandled_input(event)


func _move_mouse(pixels: Vector2) -> void:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.screen_relative = pixels
	_camera._unhandled_input(event)


func test_stands_four_metres_behind_the_player() -> void:
	var pivot: Vector3 = Vector3.UP * _camera.pivot_height
	assert_float(_camera.global_position.distance_to(pivot)).is_equal_approx(4.0, 0.001)
	assert_float(_camera.global_position.z).is_greater(3.0)
	assert_bool(_camera.is_position_in_frustum(Vector3.UP)).is_true()


func test_starts_behind_a_turned_player() -> void:
	_player.rotation_degrees.y = 90.0
	_camera.snap_behind(_player)
	# Turned by 90 degrees the player looks along -X.
	assert_float(_camera.global_position.x).is_greater(3.0)


func test_follows_the_player() -> void:
	_player.global_position = Vector3(10.0, 0.0, 3.0)
	_run(1.0)
	var pivot: Vector3 = _player.global_position + Vector3.UP * _camera.pivot_height
	assert_float(_camera.global_position.distance_to(pivot)).is_equal_approx(4.0, 0.01)


func test_follows_equally_at_any_frame_rate() -> void:
	var places: Array[Vector3] = []
	for fps: int in [30, 144]:
		_player.global_position = Vector3.ZERO
		_camera.snap_behind(_player)
		_player.global_position = Vector3(2.0, 0.0, 0.0)
		_run(0.1 if fps == 30 else 14.4 / 144.0, fps)
		places.append(_camera.global_position)
	assert_vector(places[0]).is_equal_approx(places[1], Vector3.ONE * 0.06)


func test_stays_in_front_of_the_wall_behind_the_player(
		pitch: float, test_parameters: Array = [[-60.0], [-12.0], [0.0], [35.0]]) -> void:
	# The front of the wall is half a metre behind the player.
	await _add_wall(Vector3(0.0, 5.0, 1.0), Vector3(20.0, 20.0, 1.0))
	_camera.pitch = pitch
	for turn: int in 36:
		_camera.yaw = turn * 10.0 - 180.0
		_run(0.02)
		assert_float(_camera.global_position.z).is_less(0.5 - _camera.near)


func test_comes_closer_at_once_and_goes_back_slowly() -> void:
	var wall: StaticBody3D = await _add_wall(Vector3(0.0, 5.0, 2.5), Vector3(20.0, 20.0, 1.0))
	_run(0.02)
	assert_float(_camera.global_position.z).is_between(1.5, 1.76)
	wall.free()
	await get_tree().physics_frame
	_run(0.1)
	assert_float(_camera.global_position.z).is_less(2.6)
	_run(1.0)
	assert_float(_camera.global_position.z).is_greater(3.8)


func test_does_not_go_below_the_floor() -> void:
	await _add_wall(Vector3(0.0, -0.5, 0.0), Vector3(50.0, 1.0, 50.0))
	_camera.pitch = 35.0
	_run(0.1)
	assert_float(_camera.global_position.y).is_greater(0.1)


func test_characters_do_not_push_the_camera() -> void:
	await _add_wall(Vector3(0.0, 1.0, 2.0), Vector3(1.0, 3.0, 1.0), 2)
	_run(0.1)
	assert_float(_camera.global_position.z).is_greater(3.5)


func test_lagging_behind_does_not_cross_a_wall() -> void:
	await _add_wall(Vector3(1.0, 5.0, 0.0), Vector3(0.4, 20.0, 20.0))
	_player.global_position = Vector3(2.0, 0.0, 0.0)
	_run(0.02)
	assert_float(_camera.global_position.x).is_greater(1.2)


func test_locks_on_only_close_enough(
		distance: float, locks: bool, test_parameters: Array = [[14.0, true], [16.0, false]]) -> void:
	_enemy.global_position = FRONT * distance
	_press(&"lock_on")
	assert_bool(_camera.locked_target() == _enemy).is_equal(locks)
	assert_int(_changes.size()).is_equal(1 if locks else 0)


func test_does_not_lock_on_through_a_wall() -> void:
	await _add_wall(FRONT * 3.0, Vector3(4.0, 6.0, 0.5))
	_press(&"lock_on")
	assert_object(_camera.locked_target()).is_null()


func test_lets_go_when_far_away() -> void:
	_press(&"lock_on")
	_enemy.global_position = FRONT * 19.0
	_run(0.1)
	assert_object(_camera.locked_target()).is_same(_enemy)
	_enemy.global_position = FRONT * 21.0
	_run(0.1)
	assert_object(_camera.locked_target()).is_null()
	assert_array(_changes).is_equal([_enemy, null])


func test_lets_go_when_hidden_for_a_second() -> void:
	_press(&"lock_on")
	await _add_wall(FRONT * 3.0, Vector3(4.0, 6.0, 0.5))
	_run(0.5)
	assert_object(_camera.locked_target()).is_same(_enemy)
	_run(0.6)
	assert_object(_camera.locked_target()).is_null()


func test_another_character_does_not_hide_the_enemy() -> void:
	await _add_wall(FRONT * 3.0, Vector3(4.0, 6.0, 0.5), 2)
	_press(&"lock_on")
	assert_object(_camera.locked_target()).is_same(_enemy)


func test_lets_go_with_the_button() -> void:
	_press(&"lock_on")
	_press(&"lock_on")
	assert_object(_camera.locked_target()).is_null()
	assert_array(_changes).is_equal([_enemy, null])


func test_lets_go_of_a_dead_enemy() -> void:
	_press(&"lock_on")
	_camera.enemies.erase(_enemy)
	_run(0.02)
	assert_object(_camera.locked_target()).is_null()


func test_survives_a_freed_enemy() -> void:
	_press(&"lock_on")
	_enemy.free()
	_run(0.05)
	assert_object(_camera.locked_target()).is_null()
	_press(&"lock_on")
	assert_object(_camera.locked_target()).is_null()


func test_locks_on_to_the_closest_enemy() -> void:
	var closer: Node3D = _add_node(Vector3(2.0, 0.0, 0.0))
	_camera.enemies.append(closer)
	_press(&"lock_on")
	assert_object(_camera.locked_target()).is_same(closer)


func test_shows_both_while_locked_on(
		offset: Vector3, test_parameters: Array = [
			[Vector3(0, 0, -1)], [Vector3(0, 0, 3)], [Vector3(5, 0, 0)], [Vector3(-10, 0, 8)], [Vector3(0, 0, 14)],
		]) -> void:
	_enemy.global_position = offset
	_press(&"lock_on")
	_run(1.0)
	for height: float in [0.1, 1.0, 1.8]:
		assert_bool(_camera.is_position_in_frustum(Vector3.UP * height)).is_true()
		assert_bool(_camera.is_position_in_frustum(offset + Vector3.UP * height)).is_true()
	# The enemy is further away than the player.
	assert_float(_camera.to_local(offset).z).is_less(_camera.to_local(Vector3.ZERO).z)


func test_the_player_does_not_hide_the_locked_enemy(
		offset: Vector3, test_parameters: Array = [
			[Vector3(0, 0, -2.2)], [Vector3(2.2, 0, 0)], [Vector3(0, 0, 5)], [Vector3(-10, 0, 8)],
		]) -> void:
	_enemy.global_position = offset
	_press(&"lock_on")
	_run(1.0)
	var camera: Vector2 = Vector2(_camera.global_position.x, _camera.global_position.z)
	var enemy: Vector2 = Vector2(offset.x, offset.z)
	var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(Vector2.ZERO, camera, enemy)
	# Half the width of a character.
	assert_float(nearest.length()).is_greater(0.35)


func test_hides_the_player_when_pushed_too_close() -> void:
	var model: Node3D = _add_node(Vector3.ZERO)
	_camera.player_model = model
	_run(0.1)
	assert_bool(model.visible).is_true()
	var wall: StaticBody3D = await _add_wall(Vector3(0.0, 5.0, 1.0), Vector3(20.0, 20.0, 1.0))
	_run(0.02)
	assert_bool(model.visible).is_false()
	wall.free()
	await get_tree().physics_frame
	_run(1.0)
	assert_bool(model.visible).is_true()


func test_the_player_does_not_flicker_at_the_limit() -> void:
	var model: Node3D = _add_node(Vector3.ZERO)
	_camera.player_model = model
	_camera.distance = 1.1
	model.visible = false
	_run(1.0)
	assert_bool(model.visible).is_false()
	model.visible = true
	_run(0.1)
	assert_bool(model.visible).is_true()


func test_an_enemy_on_the_same_spot_does_not_turn_the_camera() -> void:
	_enemy.global_position = Vector3.ZERO
	_press(&"lock_on")
	_run(0.5)
	assert_float(_camera.yaw).is_equal_approx(0.0, 0.01)


func test_the_mouse_turns_the_camera_within_limits() -> void:
	_move_mouse(Vector2(100.0, 0.0))
	assert_float(_camera.yaw).is_equal_approx(-100.0 * _camera.mouse_speed, 0.001)
	_move_mouse(Vector2(0.0, 10000.0))
	assert_float(_camera.pitch).is_equal(_camera.lowest_pitch)
	_move_mouse(Vector2(0.0, -10000.0))
	assert_float(_camera.pitch).is_equal(_camera.highest_pitch)


func test_the_mouse_does_not_turn_a_locked_camera() -> void:
	_press(&"lock_on")
	_move_mouse(Vector2(300.0, 0.0))
	assert_float(_camera.yaw).is_equal(0.0)


func test_ignores_input_while_a_menu_is_open() -> void:
	_camera.input_enabled = false
	_move_mouse(Vector2(300.0, 0.0))
	_press(&"lock_on")
	assert_float(_camera.yaw).is_equal(0.0)
	assert_object(_camera.locked_target()).is_null()


func test_the_stick_turns_the_camera() -> void:
	Input.action_press(&"look_right", 1.0)
	_camera._process(0.1)
	Input.action_release(&"look_right")
	assert_float(_camera.yaw).is_equal_approx(-_camera.stick_speed * 0.1, 0.01)


func test_works_without_a_player() -> void:
	_player.free()
	_press(&"lock_on")
	_run(0.05)
	assert_object(_camera.locked_target()).is_null()

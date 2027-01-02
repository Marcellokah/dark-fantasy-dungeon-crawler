extends GdUnitTestSuite
## The paladin scene with real controls and physics. Criteria 18, 37 and 42 of docs/specs/005-combat.md.

const SCENE: PackedScene = preload("res://scenes/combat/paladin.tscn")
const CAMERA: PackedScene = preload("res://scenes/combat/combat_camera.tscn")
const SKELETON: EnemyRules = preload("res://src/enemies/skeleton_swordsman/skeleton_swordsman.tres")
const TRIGGERS: Array[JoyAxis] = [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]

var _world: Node3D
var _player: Player
var _camera: CombatCamera
var _held: Array[InputEvent] = []


func before_test() -> void:
	_world = auto_free(Node3D.new())
	add_child(_world)
	_add_block(Vector3(0, -0.5, 0), Vector3(80, 1, 80))
	_player = SCENE.instantiate()
	_world.add_child(_player)
	_camera = CAMERA.instantiate()
	_world.add_child(_camera)
	_player.use_camera(_camera)
	await _wait(3)


func after_test() -> void:
	for event: InputEvent in _held.duplicate():
		_release(event)
	Engine.physics_ticks_per_second = 60


func _add_block(at: Vector3, size: Vector3) -> void:
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = size
	var body: StaticBody3D = StaticBody3D.new()
	body.add_child(shape)
	body.position = at
	_world.add_child(body)


func _add_enemy(at: Vector3) -> EnemyBrain:
	var node: Node3D = Node3D.new()
	_world.add_child(node)
	node.global_position = at
	var brain: EnemyBrain = EnemyBrain.new(SKELETON)
	_player.add_opponent(node, brain)
	_camera.enemies.append(node)
	return brain


func _wait(steps: int) -> void:
	for i: int in steps:
		await get_tree().physics_frame


func _key(code: Key) -> InputEvent:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	return event


func _mouse(button: MouseButton) -> InputEvent:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = button
	return event


func _pad(button: JoyButton) -> InputEvent:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = button
	return event


func _axis(axis: JoyAxis, value: float) -> InputEvent:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	return event


func _press(event: InputEvent) -> void:
	if not event is InputEventJoypadMotion:
		event.set(&"pressed", true)
	_held.append(event)
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _release(event: InputEvent) -> void:
	_held.erase(event)
	var up: InputEvent = event.duplicate()
	up.set(&"axis_value" if event is InputEventJoypadMotion else &"pressed", 0.0 if event is InputEventJoypadMotion else false)
	Input.parse_input_event(up)
	Input.flush_buffered_events()


func test_every_action_starts_with_keyboard_and_mouse_or_with_a_controller(
		event: InputEvent, action: StringName, test_parameters: Array = [
			[_mouse(MOUSE_BUTTON_LEFT), &"light"], [_key(KEY_E), &"heavy"], [_key(KEY_F), &"parry"],
			[_key(KEY_SPACE), &"roll"], [_pad(JOY_BUTTON_RIGHT_SHOULDER), &"light"],
			[_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0), &"heavy"], [_axis(JOY_AXIS_TRIGGER_LEFT, 1.0), &"parry"],
			[_pad(JOY_BUTTON_B), &"roll"],
		]) -> void:
	_press(event)
	await _wait(3)
	assert_object(_player.runner.current).is_not_null()
	assert_str(_player.runner.current.id).is_equal(action)


func test_shield_and_sprint_with_both(shield: InputEvent, sprint: InputEvent, forward: InputEvent,
		test_parameters: Array = [
			[_mouse(MOUSE_BUTTON_RIGHT), _key(KEY_SHIFT), _key(KEY_W)],
			[_pad(JOY_BUTTON_LEFT_SHOULDER), _pad(JOY_BUTTON_LEFT_STICK), _axis(JOY_AXIS_LEFT_Y, -1.0)],
		]) -> void:
	_press(forward)
	_press(sprint)
	await _wait(3)
	assert_bool(_player.stamina.is_sprinting()).is_true()
	_press(shield)
	await _wait(3)
	assert_bool(_player.stamina.is_shield_up()).is_true()
	assert_bool(_player.stamina.is_sprinting()).is_false()


func test_a_held_trigger_attacks_only_once() -> void:
	_press(_axis(JOY_AXIS_TRIGGER_RIGHT, 0.8))
	await _wait(3)
	var started: Array[CombatAction] = []
	_player.runner.started.connect(func(action: CombatAction) -> void: started.append(action))
	for i: int in 90:
		_press(_axis(JOY_AXIS_TRIGGER_RIGHT, 0.8 + 0.002 * i))
		await _wait(1)
	assert_array(started).is_empty()


func test_runs_over_real_ground(ticks: int, sprint: bool, expected: float, test_parameters: Array = [
	[30, false, 4.5], [60, false, 4.5], [144, false, 4.5], [30, true, 6.5], [144, true, 6.5],
]) -> void:
	Engine.physics_ticks_per_second = ticks
	_press(_key(KEY_W))
	if sprint:
		_press(_key(KEY_SHIFT))
	await _wait(3)
	var start: Vector3 = _player.global_position
	await _wait(ticks)
	assert_float(_player.global_position.distance_to(start)).is_equal_approx(expected, 0.07)
	assert_float(_player.global_position.y).is_equal_approx(0.0, 0.02)


func test_walls_stop_a_roll() -> void:
	_add_block(Vector3(0, 1, 2.5), Vector3(10, 4, 1))
	_press(_key(KEY_SPACE))
	await _wait(50)
	assert_float(_player.global_position.z).is_between(1.5, 1.75)


func test_forward_is_where_the_camera_looks() -> void:
	_camera.yaw = 90.0
	_press(_key(KEY_W))
	await _wait(30)
	assert_float(_player.global_position.x).is_less(-1.5)
	assert_float(_player.global_position.z).is_equal_approx(0.0, 0.01)
	# The body turned that way too.
	assert_float((-_player.global_basis.z).x).is_less(-0.99)


func test_forward_leads_to_the_locked_enemy() -> void:
	_add_enemy(Vector3(6, 0, -6))
	_camera.toggle_lock()
	_press(_key(KEY_W))
	await _wait(60)
	assert_float(_player.global_position.x).is_greater(2.5)
	assert_float(_player.global_position.z).is_equal_approx(-_player.global_position.x, 0.05)


func test_an_open_menu_stops_everything_but_the_running_action() -> void:
	_press(_key(KEY_W))
	_press(_mouse(MOUSE_BUTTON_RIGHT))
	_press(_key(KEY_E))
	await _wait(3)
	_player.input_enabled = false
	_press(_key(KEY_SPACE))
	await _wait(3)
	assert_str(_player.runner.current.id).is_equal(&"heavy")
	await _wait(90)
	var start: Vector3 = _player.global_position
	await _wait(10)
	assert_object(_player.runner.current).is_null()
	assert_bool(_player.stamina.is_shield_up()).is_false()
	assert_vector(_player.global_position).is_equal_approx(start, Vector3.ONE * 0.001)


func test_hits_are_settled_in_the_scene() -> void:
	var enemy: EnemyBrain = _add_enemy(Vector3(0, 0, -2))
	_press(_mouse(MOUSE_BUTTON_LEFT))
	await _wait(40)
	assert_int(enemy.health.current).is_equal(60)


func test_an_enemy_that_left_the_scene_is_forgotten() -> void:
	_add_enemy(Vector3(0, 0, -1.2))
	_camera.enemies[0].free()
	_camera.enemies.clear()
	_press(_key(KEY_E))
	await _wait(50)
	assert_dict(_player.attacks.targets).is_empty()
	assert_float(_player.global_position.z).is_equal_approx(-1.0, 0.05)


func test_a_dead_enemy_does_not_stop_a_step() -> void:
	_add_enemy(Vector3(0, 0, -1.2)).receive(80.0)
	_press(_key(KEY_E))
	await _wait(50)
	assert_float(_player.global_position.z).is_equal_approx(-1.0, 0.05)


func test_dies_once_and_then_ignores_the_controls() -> void:
	var deaths: Array[int] = [0]
	_player.died.connect(func() -> void: deaths[0] += 1)
	_player.defender.receive(200.0, Vector3.FORWARD)
	_player.health.hit(10.0)
	_press(_key(KEY_W))
	_press(_key(KEY_E))
	await _wait(40)
	assert_bool(_player.is_dead()).is_true()
	assert_int(deaths[0]).is_equal(1)
	assert_object(_player.runner.current).is_null()
	assert_float(Vector2(_player.global_position.x, _player.global_position.z).length()).is_equal_approx(0.0, 0.001)


func test_the_body_fits_the_camera() -> void:
	# Smaller, and the camera would jump to the head at a wall.
	assert_float((_player.get_node("Shape") as CollisionShape3D).shape.get("radius")).is_greater_equal(0.3)
	assert_int(_player.collision_layer).is_equal(2)
	assert_object(_camera.player_model).is_same(_player.model)


func test_the_camera_sees_the_place_after_moving() -> void:
	_camera.follow_speed = 10000.0
	_press(_key(KEY_W))
	await _wait(20)
	# Both orders: physics steps for the lock, frames for the picture.
	assert_int(_player.process_physics_priority).is_less(_camera.process_physics_priority)
	await get_tree().process_frame
	await get_tree().process_frame
	_camera.update_view(0.01)
	assert_float(_camera.global_position.z - _player.global_position.z).is_equal_approx(4.0 * cos(deg_to_rad(_camera.pitch)), 0.05)

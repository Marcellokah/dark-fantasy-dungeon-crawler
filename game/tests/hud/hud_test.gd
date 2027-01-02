extends GdUnitTestSuite
## The HUD scene with the real player, camera and physics. Criteria 1, 7, 9, 11, 13 and 22 of docs/specs/010-hud.md.

const SCENE: PackedScene = preload("res://scenes/hud/hud.tscn")
const PALADIN: PackedScene = preload("res://scenes/combat/paladin.tscn")
const CAMERA: PackedScene = preload("res://scenes/combat/combat_camera.tscn")
const SKELETON: EnemyRules = preload("res://src/enemies/skeleton_swordsman/skeleton_swordsman.tres")
## A brain that nobody advances notices nothing, even this close.
const AHEAD: Vector3 = Vector3(0, 0, -5)

var _window: SubViewport
var _world: Node3D
var _player: Player
var _camera: CombatCamera
var _hud: Hud
var _nodes: Dictionary[EnemyBrain, Node3D] = {}


func before_test() -> void:
	_nodes.clear()
	_window = auto_free(SubViewport.new())
	_window.size = Vector2i(1280, 720)
	_window.own_world_3d = true
	_window.handle_input_locally = true
	add_child(_window)
	_world = Node3D.new()
	_window.add_child(_world)
	_add_block(Vector3(0, -0.5, 0), Vector3(80, 1, 80))
	_player = PALADIN.instantiate()
	_world.add_child(_player)
	_camera = CAMERA.instantiate()
	_world.add_child(_camera)
	_player.use_camera(_camera)
	_hud = SCENE.instantiate()
	_window.add_child(_hud)
	_hud.show_player(_player, _camera)
	# The tests move the time of the HUD themselves.
	_hud.set_process(false)
	await _physics(3)


func after_test() -> void:
	Input.action_release(&"sprint")
	Input.action_release(&"move_forward")
	Input.action_release(&"attack_light")


func _physics(steps: int) -> void:
	for i: int in steps:
		await get_tree().physics_frame


func _pass(seconds: float) -> void:
	for i: int in roundi(seconds * 60.0):
		_hud._process(1.0 / 60.0)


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
	node.position = at
	_world.add_child(node)
	var brain: EnemyBrain = EnemyBrain.new(SKELETON)
	_camera.enemies.append(node)
	_hud.add_enemy(node, brain)
	_nodes[brain] = node
	return brain


func _bar(path: String) -> HudBar:
	return _hud.get_node(path)


func _enemy_bar(index: int = 0) -> HudOverheadBar:
	return _hud.get_node("Enemies").get_child(index)


func _share(bar: HudBar) -> float:
	return float(bar.filled) / bar.length


func _is_seen(bar: HudBar) -> bool:
	return bar.visible and bar.modulate.a > 0.0


func test_shows_the_share_of_everybody() -> void:
	var skeleton: EnemyBrain = _add_enemy(AHEAD)
	_player.health.hit(60.0)
	_player.stamina.spend(18.0)
	skeleton.receive(20.0)
	_pass(0.1)
	var pixel: float = 1.0 / 30.0
	assert_float(_share(_bar("Fixed/Health"))).is_equal_approx(0.5, pixel)
	assert_float(_share(_bar("Fixed/Stamina"))).is_equal_approx(0.82, pixel)
	assert_float(_share(_enemy_bar())).is_equal_approx(0.75, pixel)
	assert_int(_bar("Fixed/Health").length).is_equal(90)
	assert_int(_bar("Fixed/Stamina").length).is_equal(75)
	assert_int(_enemy_bar().length).is_equal(30)


func test_shows_the_lost_part_and_lets_it_fade() -> void:
	_player.health.hit(60.0)
	_pass(0.1)
	var bar: HudBar = _bar("Fixed/Health")
	assert_int(bar.lost_until).is_equal(90)
	assert_float(bar.lost_opacity).is_equal(1.0)
	_pass(0.75)
	assert_float(bar.lost_opacity).is_between(0.2, 0.8)
	_pass(0.3)
	assert_int(bar.lost_until).is_equal(bar.filled)


func test_fits_on_every_screen(window: Vector2i, test_parameters: Array = [
	[Vector2i(1280, 720)], [Vector2i(1920, 1080)], [Vector2i(2560, 1080)], [Vector2i(1280, 800)],
]) -> void:
	_window.size = window
	_pass(0.1)
	var health: Rect2 = _bar("Fixed/Health").get_global_rect()
	var stamina: Rect2 = _bar("Fixed/Stamina").get_global_rect()
	var margin: float = 6.0 * HudScale.pixel(window.y)
	var inside: Rect2 = Rect2(Vector2.ZERO, window).grow(-margin)
	assert_bool(inside.encloses(health)).is_true()
	assert_bool(inside.encloses(stamina)).is_true()
	assert_bool(health.intersects(stamina)).is_false()
	assert_float(stamina.position.y).is_greater(health.position.y)
	assert_float(health.position.x).is_equal(stamina.position.x)


func test_longest_bars_fit_too() -> void:
	_player.health.add_and_grow(&"test", [StatModifier.flat(StatModifier.Stat.MAX_HEALTH, 500.0)])
	_pass(0.1)
	assert_int(_bar("Fixed/Health").length).is_equal(150)
	assert_bool(Rect2(0, 0, 1280, 720).encloses(_bar("Fixed/Health").get_global_rect())).is_true()


func test_is_hidden_in_calm() -> void:
	_add_enemy(AHEAD)
	_pass(1.0)
	assert_bool(_is_seen(_bar("Fixed/Health"))).is_false()
	assert_bool(_is_seen(_bar("Fixed/Stamina"))).is_false()
	assert_bool(_is_seen(_enemy_bar())).is_false()


func test_comes_up_when_an_enemy_notices_the_player() -> void:
	var skeleton: EnemyBrain = _add_enemy(AHEAD)
	_pass(1.0)
	skeleton.advance(0.01, Vector3(0, 0, 5))
	_pass(0.1)
	assert_float(_bar("Fixed/Health").modulate.a).is_equal(1.0)
	assert_float(_bar("Fixed/Stamina").modulate.a).is_equal(1.0)


func test_comes_up_when_locked_on() -> void:
	_add_enemy(AHEAD)
	_camera.toggle_lock()
	_pass(0.1)
	assert_float(_bar("Fixed/Health").modulate.a).is_equal(1.0)
	assert_bool(_is_seen(_enemy_bar())).is_true()


func test_an_enemy_that_left_the_scene_chases_nobody() -> void:
	var skeleton: EnemyBrain = _add_enemy(AHEAD)
	skeleton.advance(0.01, Vector3(0, 0, 5))
	_pass(0.1)
	_nodes[skeleton].free()
	_pass(4.6)
	assert_int(_hud.get_node("Enemies").get_child_count()).is_equal(0)
	assert_float(_bar("Fixed/Health").modulate.a).is_equal(0.0)


func test_sprinting_brings_up_only_the_stamina() -> void:
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	await _physics(10)
	_pass(0.1)
	assert_float(_bar("Fixed/Stamina").modulate.a).is_equal(1.0)
	assert_float(_bar("Fixed/Health").modulate.a).is_equal(0.0)


func test_an_open_menu_keeps_what_is_seen() -> void:
	_player.health.hit(20.0)
	_pass(0.1)
	_hud.menu_open = true
	_pass(10.0)
	assert_float(_bar("Fixed/Health").modulate.a).is_equal(1.0)


func test_notify_brings_up_the_hud() -> void:
	_hud.notify()
	_pass(0.1)
	assert_float(_bar("Fixed/Health").modulate.a).is_equal(1.0)


func test_takes_no_mouse_and_no_focus() -> void:
	_add_enemy(AHEAD)
	var controls: Array[Node] = _hud.find_children("*", "Control", true, false)
	assert_int(controls.size()).is_equal(5)
	for control: Control in controls:
		assert_int(control.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
		assert_int(control.focus_mode).is_equal(Control.FOCUS_NONE)
	assert_bool(_hud.is_processing_input() or _hud.is_processing_unhandled_input()).is_false()


func test_the_controls_work_over_the_hud() -> void:
	_player.health.hit(20.0)
	_pass(0.1)
	var before: float = _camera.yaw
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = _bar("Fixed/Health").get_global_rect().get_center()
	motion.screen_relative = Vector2(50, 0)
	_window.push_input(motion)
	assert_float(_camera.yaw).is_not_equal(before)
	Input.action_press(&"attack_light")
	await _physics(2)
	assert_bool(_player.runner.is_busy()).is_true()


func test_floats_above_the_head() -> void:
	var skeleton: EnemyBrain = _add_enemy(AHEAD)
	skeleton.receive(20.0)
	_pass(0.1)
	var bar: HudBar = _enemy_bar()
	var head: Vector2 = _camera.unproject_position(AHEAD + Vector3.UP * 1.8)
	assert_bool(_is_seen(bar)).is_true()
	assert_float(bar.get_global_rect().get_center().x).is_equal_approx(head.x, 1.0)
	assert_float(bar.get_global_rect().end.y).is_between(head.y - 80.0, head.y)


func test_has_no_bar_where_it_does_not_fit(at: Vector3, test_parameters: Array = [
	# Beyond the left edge, just over the edge, too close so the head is above the picture, and behind the camera.
	[Vector3(-30, 0, -5)], [Vector3(-9.6, 0, -5)], [Vector3(0, 6, -5)], [Vector3(0, 0, 12)],
]) -> void:
	_add_enemy(at).receive(20.0)
	_pass(0.1)
	assert_float(_enemy_bar().modulate.a).is_equal(1.0)
	assert_bool(_is_seen(_enemy_bar())).is_false()


func test_a_bar_cut_by_the_edge_is_not_shown() -> void:
	var skeleton: EnemyBrain = _add_enemy(AHEAD)
	skeleton.receive(20.0)
	var bar: HudBar = _enemy_bar()
	var was_seen: bool = false
	# Walks out of the picture to the left: it must go before it is cut, not after.
	for step: int in 200:
		_nodes[skeleton].position.x = -step * 0.05
		_pass(0.02)
		if not bar.visible:
			break
		was_seen = true
		assert_float(bar.position.x).is_greater_equal(0.0)
	assert_bool(was_seen).is_true()
	assert_bool(bar.visible).is_false()
	assert_float(bar.position.x).is_between(-20.0, 0.0)


func test_a_wall_in_front_of_the_head_hides_the_bar() -> void:
	_add_enemy(AHEAD).receive(20.0)
	_add_block(Vector3(0, 1.5, -3), Vector3(4, 3, 0.5))
	await _physics(2)
	_pass(0.1)
	assert_bool(_is_seen(_enemy_bar())).is_false()


func test_a_wall_that_hides_only_the_head_is_enough() -> void:
	_add_enemy(AHEAD).receive(20.0)
	# The camera could see the place of the bar over it.
	_add_block(Vector3(0, 0.975, -4.5), Vector3(4, 1.95, 0.2))
	await _physics(2)
	_pass(0.1)
	assert_bool(_is_seen(_enemy_bar())).is_false()


func test_a_wall_does_not_hide_the_bar_of_the_target() -> void:
	_add_enemy(AHEAD)
	_camera.toggle_lock()
	_add_block(Vector3(0, 1.5, -3), Vector3(4, 3, 0.5))
	await _physics(2)
	_pass(0.1)
	assert_object(_camera.locked_target()).is_not_null()
	assert_bool(_is_seen(_enemy_bar())).is_true()


func test_the_fixed_bars_are_in_front_and_the_closer_enemy_too() -> void:
	var close: EnemyBrain = _add_enemy(AHEAD)
	_add_enemy(AHEAD * 2.0)
	_pass(0.1)
	assert_object(_enemy_bar(1).enemy).is_same(_nodes[close])
	_nodes[close].position = AHEAD * 3.0
	_pass(0.1)
	assert_object(_enemy_bar(0).enemy).is_same(_nodes[close])
	assert_int(_hud.get_node("Fixed").get_index()).is_greater(_hud.get_node("Enemies").get_index())


func test_follows_after_the_camera_has_moved() -> void:
	assert_int(_hud.process_priority).is_greater(_camera.process_priority)


func test_disappears_with_the_player() -> void:
	_add_enemy(AHEAD).receive(20.0)
	_player.health.hit(20.0)
	_pass(0.1)
	_player.free()
	_pass(0.1)
	assert_bool(_bar("Fixed/Health").is_visible_in_tree()).is_false()
	assert_bool(_enemy_bar().is_visible_in_tree()).is_false()


func test_a_lintel_over_the_head_does_not_hide_the_bar() -> void:
	_add_enemy(AHEAD).receive(20.0)
	_add_block(Vector3(0, 2.25, -4.8), Vector3(4, 0.5, 0.1))
	await _physics(2)
	_pass(0.1)
	assert_bool(_is_seen(_enemy_bar())).is_true()


func test_the_lock_shows_the_bar_of_the_target_only() -> void:
	_add_enemy(AHEAD * 2.0)
	var close: EnemyBrain = _add_enemy(AHEAD)
	_camera.toggle_lock()
	_pass(0.1)
	for bar: HudOverheadBar in _hud.get_node("Enemies").get_children():
		assert_bool(_is_seen(bar)).is_equal(bar.enemy == _nodes[close])

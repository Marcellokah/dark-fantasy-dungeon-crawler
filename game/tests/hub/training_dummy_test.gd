extends GdUnitTestSuite
## Criterion 10 of docs/specs/011-hub.md. The last tests use the real player, camera and HUD.

const HUD: PackedScene = preload("res://scenes/hud/hud.tscn")
const PALADIN: PackedScene = preload("res://scenes/combat/paladin.tscn")
const CAMERA: PackedScene = preload("res://scenes/combat/combat_camera.tscn")
## Close enough for the sword, and for a skeleton to notice the player.
const AHEAD: Vector3 = Vector3(0, 0, -1.5)

var _dummy: TrainingDummy
var _player: Player
var _camera: CombatCamera
var _hud: Hud


func before_test() -> void:
	_dummy = TrainingDummy.new()


func after_test() -> void:
	Input.action_release(&"attack_light")


func _run(seconds: float, fps: int = 60) -> void:
	for i: int in roundi(seconds * fps):
		_dummy.advance(1.0 / fps, -AHEAD)


func test_is_full_again_at_once_after_two_hits_of_40() -> void:
	assert_int(_dummy.health.current).is_equal(80)
	_dummy.receive(40.0)
	assert_int(_dummy.health.current).is_equal(40)
	assert_int(_dummy.receive(40.0)).is_equal(40)
	assert_int(_dummy.health.current).is_equal(80)
	assert_bool(_dummy.is_dead()).is_false()


func test_is_full_again_after_a_hit_larger_than_its_health() -> void:
	_dummy.receive(500.0)
	assert_int(_dummy.health.current).is_equal(80)


func test_refills_three_seconds_after_a_hit(fps: int, test_parameters: Array = [[30], [60], [144]]) -> void:
	_dummy.receive(20.0)
	assert_int(_dummy.health.current).is_equal(60)
	_run(2.9, fps)
	assert_int(_dummy.health.current).is_equal(60)
	_run(0.2, fps)
	assert_int(_dummy.health.current).is_equal(80)


func test_the_last_hit_counts() -> void:
	_dummy.receive(20.0)
	_run(2.0)
	_dummy.receive(20.0)
	_run(2.9)
	assert_int(_dummy.health.current).is_equal(40)
	_run(0.2)
	assert_int(_dummy.health.current).is_equal(80)


func test_a_short_freeze_does_not_delay_the_refill() -> void:
	_dummy.receive(20.0)
	_dummy.runner.paused = true
	_run(3.1)
	assert_int(_dummy.health.current).is_equal(80)


func test_reports_the_refill_once() -> void:
	_dummy.receive(20.0)
	var changes: Array[int] = []
	_dummy.health.changed.connect(func() -> void: changes.append(_dummy.health.current))
	_run(10.0)
	assert_array(changes).is_equal([80])


func test_never_acts() -> void:
	var facing: Vector3 = _dummy.facing
	for i: int in 20:
		_dummy.receive(30.0)
		for step: int in 60:
			_dummy.advance(1.0 / 60.0, Vector3(1, 0, 0.5))
			assert_vector(_dummy.velocity).is_equal(Vector3.ZERO)
			assert_bool(_dummy.runner.is_busy() or _dummy.runner.is_staggered()).is_false()
	assert_vector(_dummy.facing).is_equal(facing)


func test_only_a_hit_is_a_fight_and_only_for_a_moment() -> void:
	_run(1.0)
	assert_bool(_dummy.has_noticed()).is_false()
	_dummy.receive(20.0)
	_run(0.05)
	assert_bool(_dummy.has_noticed()).is_true()
	_run(0.1)
	assert_bool(_dummy.has_noticed()).is_false()


func test_the_numbers_can_be_tuned() -> void:
	var rules: DummyRules = DummyRules.new()
	rules.max_health = 200
	rules.refill_time = 1.0
	_dummy = TrainingDummy.new(rules)
	_dummy.receive(20.0)
	assert_int(_dummy.health.current).is_equal(180)
	_run(1.1)
	assert_int(_dummy.health.current).is_equal(200)


func _build_scene() -> void:
	var window: SubViewport = auto_free(SubViewport.new())
	window.size = Vector2i(1280, 720)
	window.own_world_3d = true
	add_child(window)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(80, 1, 80)
	var floor_body: StaticBody3D = StaticBody3D.new()
	floor_body.position.y = -0.5
	floor_body.add_child(shape)
	window.add_child(floor_body)
	var node: Node3D = Node3D.new()
	node.position = AHEAD
	window.add_child(node)
	_player = PALADIN.instantiate()
	window.add_child(_player)
	_camera = CAMERA.instantiate()
	window.add_child(_camera)
	_player.use_camera(_camera)
	_player.add_opponent(node, _dummy)
	_camera.enemies.append(node)
	_hud = HUD.instantiate()
	window.add_child(_hud)
	_hud.show_player(_player, _camera)
	_hud.add_enemy(node, _dummy)
	# The tests move the time of the HUD themselves.
	_hud.set_process(false)


func _physics(steps: int) -> void:
	for i: int in steps:
		await get_tree().physics_frame


## The dummy and the HUD together, without the player.
func _pass(seconds: float) -> void:
	for i: int in roundi(seconds * 60.0):
		_dummy.advance(1.0 / 60.0, -AHEAD)
		_hud._process(1.0 / 60.0)


func _opacity() -> float:
	return (_hud.get_node("Fixed/Health") as CanvasItem).modulate.a


func test_the_sword_of_the_player_hits_it() -> void:
	_build_scene()
	await _physics(3)
	Input.action_press(&"attack_light")
	await _physics(50)
	assert_int(_dummy.health.current).is_equal(60)
	assert_int(_player.health.current).is_equal(_player.health.maximum())


func test_can_be_locked_on_even_after_its_health_ran_out() -> void:
	_build_scene()
	await _physics(3)
	_camera.toggle_lock()
	assert_object(_camera.locked_target()).is_not_null()
	_dummy.receive(80.0)
	await _physics(3)
	assert_object(_camera.locked_target()).is_not_null()


func test_shows_the_bar_of_an_enemy_and_brings_up_the_hud_for_four_seconds() -> void:
	_build_scene()
	await _physics(3)
	_pass(1.0)
	var bar: HudOverheadBar = _hud.get_node("Enemies").get_child(0)
	assert_float(_opacity()).is_equal(0.0)
	assert_bool(bar.visible and bar.modulate.a > 0.0).is_false()
	_dummy.receive(20.0)
	_pass(0.1)
	assert_float(_opacity()).is_equal(1.0)
	assert_bool(bar.visible and bar.modulate.a > 0.0).is_true()
	assert_float(float(bar.filled) / bar.length).is_equal_approx(0.75, 1.0 / 30.0)
	_pass(3.8)
	assert_float(_opacity()).is_equal(1.0)
	_pass(0.9)
	assert_float(_opacity()).is_equal(0.0)

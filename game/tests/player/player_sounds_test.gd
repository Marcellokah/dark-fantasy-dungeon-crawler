extends GdUnitTestSuite
## The real paladin scene with its real sounds. Criteria 6 and 7 of docs/specs/009-audio.md.

const SCENE: PackedScene = preload("res://scenes/combat/paladin.tscn")
const SKELETON: EnemyRules = preload("res://src/enemies/skeleton_swordsman/skeleton_swordsman.tres")

var _player: Player
var _heard: Array[String] = []
var _known: Array[SoundVoice] = []


func before_test() -> void:
	Sounds.stop_all()
	_heard = []
	_known = []
	var world: Node3D = auto_free(Node3D.new())
	add_child(world)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	var ground: StaticBody3D = StaticBody3D.new()
	ground.add_child(shape)
	world.add_child(ground)
	_player = SCENE.instantiate()
	world.add_child(_player)
	# Tests move the time themselves.
	for node: Node in [_player, _player.model, _player.sounds]:
		node.set_physics_process(false)
		node.set_process(false)


func after_test() -> void:
	Sounds.stop_all()


func test_a_swing_is_heard_when_its_strike_begins(heavy: bool, windup: float, sound: String, test_parameters: Array = [
	[false, 0.3, "swing_light"], [true, 0.65, "swing_heavy"],
]) -> void:
	if heavy:
		_player.attacks.heavy()
	else:
		_player.attacks.light()
	_run(windup - 0.03)
	assert_array(_heard).is_empty()
	_run(0.06)
	assert_array(_heard).is_equal([sound])
	_run(1.5)
	assert_array(_heard).is_equal([sound])


func test_an_interrupted_attack_has_no_swing() -> void:
	_player.attacks.light()
	_run(0.2)
	_player.runner.stagger(0.3)
	_run(1.0)
	assert_array(_heard).is_empty()


func test_a_roll_is_heard_at_once_and_a_parry_makes_no_swing() -> void:
	_player.runner.request(_player.roll)
	_run(0.0)
	assert_array(_heard).is_equal(["roll"])
	_run(1.0)
	_player.runner.request(_player.parry)
	_run(1.5)
	assert_array(_heard).is_equal(["roll"])


func test_a_wound_grunts_and_a_deadly_one_has_the_last_breath_once() -> void:
	_strike(Defender.Result.HURT)
	assert_array(_heard).is_equal(["grunt"])
	_player.health.hit(10000.0)
	_strike(Defender.Result.HURT)
	_strike(Defender.Result.HURT)
	assert_array(_heard).is_equal(["grunt", "last_breath"])


func test_a_defended_strike_has_no_voice() -> void:
	for result: Defender.Result in [Defender.Result.BLOCKED, Defender.Result.PARRIED, Defender.Result.EVADED, Defender.Result.GUARD_BROKEN]:
		_strike(result)
	assert_array(_heard).is_empty()


func test_panting_fades_within_half_a_second_from_thirty() -> void:
	_player.stamina.spend(100.0)
	_listen()
	assert_array(_heard).is_equal(["panting"])
	var voice: SoundVoice = _known[0]
	assert_bool(((voice.node() as AudioStreamPlayer).stream as AudioStreamOggVorbis).loop).is_true()
	var full: float = (voice.node() as AudioStreamPlayer).volume_linear
	_player.stamina.spend(-29.0)
	await _wait(0.2)
	assert_float((voice.node() as AudioStreamPlayer).volume_linear).is_equal_approx(full, 0.0001)
	_player.stamina.spend(-1.0)
	await _wait(0.1)
	assert_bool(voice.is_playing()).is_true()
	assert_float((voice.node() as AudioStreamPlayer).volume_linear).is_less(full)
	await _wait(0.45)
	assert_bool(voice.is_playing()).is_false()


func test_a_broken_guard_leaves_the_player_panting() -> void:
	_player.stamina.spend(90.0)
	_player.stamina.shield_held = true
	assert_int(_player.defender.receive(25.0, _player.defender.facing)).is_equal(Defender.Result.GUARD_BROKEN)
	_listen()
	assert_array(_heard).is_equal(["panting"])


func test_death_ends_the_panting_at_once_for_good() -> void:
	_player.stamina.spend(100.0)
	_listen()
	_player.health.hit(10000.0)
	assert_bool(_known[0].is_playing()).is_false()
	_player.stamina.spend(-100.0)
	_player.stamina.spend(100.0)
	_listen()
	assert_array(_heard).is_equal(["panting"])


func test_getting_out_of_breath_again_during_the_fade_pants_on() -> void:
	_player.stamina.spend(100.0)
	_listen()
	_player.stamina.spend(-40.0)
	await _wait(0.1)
	_player.stamina.spend(100.0)
	_listen()
	await _wait(0.6)
	assert_array(_heard).is_equal(["panting", "panting"])
	assert_bool(_known[0].is_playing()).is_false()
	assert_bool(_known[1].is_playing()).is_true()


func test_the_panting_leaves_with_the_player() -> void:
	_player.stamina.spend(100.0)
	_listen()
	_player.get_parent().remove_child(_player)
	assert_bool(_known[0].is_playing()).is_false()
	_player.free()


## Two steps are 2.3 metres long.
func test_steps_follow_the_distance(fps: int, speed: float, sprint: bool, steps: int, sound: String, test_parameters: Array = [
	[30, 4.5, false, 7, "step_run"], [144, 4.5, false, 7, "step_run"], [60, 6.5, true, 11, "step_sprint"], [60, 0.0, false, 0, ""],
]) -> void:
	await _stand()
	_player.stamina.moving = true
	_player.stamina.sprint_held = sprint
	_player.velocity = Vector3.FORWARD * speed
	for i: int in fps * 2:
		_player.model.update(1.0 / fps)
		_listen()
	assert_int(_heard.size()).is_between(steps, steps + 1 if steps > 0 else 0)
	for heard: String in _heard:
		assert_str(heard).is_equal(sound)


func test_no_steps_in_the_air_or_during_a_roll() -> void:
	_player.velocity = Vector3.FORWARD * 4.5
	_player.model.update(1.0)
	_listen()
	assert_array(_heard).is_empty()
	await _stand()
	_player.runner.request(_player.roll)
	_player.velocity = Vector3.FORWARD * 6.0
	for i: int in 30:
		_player.model.update(0.02)
		_listen()
	assert_array(_heard).is_equal(["roll"])


## Notes the name of every sound that has started since the last call.
func _listen() -> void:
	for voice: SoundVoice in Sounds.active_voices():
		if voice in _known:
			continue
		_known.append(voice)
		assert_bool(voice.own).is_true()
		var file: String = (voice.node() as AudioStreamPlayer).stream.resource_path.get_file().get_basename()
		_heard.append(file.rstrip("_0123456789"))


func _run(seconds: float) -> void:
	for i: int in maxi(1, roundi(seconds * 100.0)):
		if seconds > 0.0:
			_player.defender.advance(0.01)
		_player.sounds._physics_process(0.01)
		_listen()


func _strike(result: Defender.Result) -> void:
	_player.attacks.was_struck.emit(EnemyBrain.new(SKELETON), result)
	_listen()


func _stand() -> void:
	_player.velocity = Vector3.DOWN
	await get_tree().physics_frame
	_player.move_and_slide()
	assert_bool(_player.is_on_floor()).is_true()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

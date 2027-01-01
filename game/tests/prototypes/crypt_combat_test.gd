extends GdUnitTestSuite
## Plays the real scene without a screen.

var _crypt: Crypt


func before_test() -> void:
	_crypt = auto_free((load("res://prototypes/crypt/crypt.tscn") as PackedScene).instantiate())
	add_child(_crypt)
	for enemy: CryptEnemy in _crypt.enemies:
		enemy.set_physics_process(false)
	await _frames(5)


func after_test() -> void:
	Engine.time_scale = 1.0
	for action: StringName in [&"crypt_sprint", &"crypt_forward"]:
		Input.action_release(action)


func test_light_attack_hits_once() -> void:
	var enemy: CryptEnemy = _crypt.enemies[0]
	_place_in_front(enemy, 1.6)
	assert_bool(_crypt.player.try_light()).is_true()
	await _until_free(_crypt.player)
	assert_float(enemy.rules.health).is_equal(60.0 - 22.0)


func test_attack_misses_enemy_behind() -> void:
	var enemy: CryptEnemy = _crypt.enemies[0]
	_place_in_front(enemy, -1.6)
	_crypt.player.try_light()
	await _until_free(_crypt.player)
	assert_float(enemy.rules.health).is_equal(60.0)


func test_roll_avoids_damage_only_in_its_safe_window() -> void:
	var player: CryptPlayer = _crypt.player
	player.try_roll()
	await _until(func() -> bool: return player.state_time > 0.15)
	assert_bool(player.take_hit(30.0, Vector3.ZERO)).is_false()
	await _until(func() -> bool: return player.state_time > CryptPlayer.ROLL_SAFE_UNTIL + 0.02)
	assert_bool(player.take_hit(30.0, Vector3.ZERO)).is_true()
	assert_float(player.rules.health).is_equal(70.0)


func test_early_second_press_chains_into_the_second_slash() -> void:
	var player: CryptPlayer = _crypt.player
	player.request(player.try_light)
	await _until(func() -> bool: return player.state_time > 0.27)
	player.request(player.try_light)
	await _until(func() -> bool: return player.move.style == AttackMove.Style.SLASH_LEFT, 40)


func test_chaining_without_stamina_does_not_cancel_recovery() -> void:
	var player: CryptPlayer = _crypt.player
	player.rules.stamina = 5.0
	player.try_light()
	await _until(func() -> bool: return player.state_time > 0.42)
	assert_bool(player.try_light()).is_false()
	assert_int(player.state).is_equal(CryptFighter.State.ATTACK)


func test_heavy_attack_hits_every_enemy_in_the_arc_once() -> void:
	_place_in_front(_crypt.enemies[0], 1.5)
	_place_in_front(_crypt.enemies[1], 1.5)
	_crypt.enemies[1].global_position.x += 0.8
	_crypt.player.try_heavy()
	await _until_free(_crypt.player)
	assert_float(_crypt.enemies[0].rules.health).is_equal(12.0)
	assert_float(_crypt.enemies[1].rules.health).is_equal(12.0)


func test_pillar_blocks_an_attack() -> void:
	var enemy: CryptEnemy = _crypt.enemies[0]
	# The first right-hand pillar stands at x 4.3, z 14.
	_crypt.player.global_position = Vector3(4.3, 0.05, 15.0)
	enemy.global_position = Vector3(4.3, 0.05, 13.0)
	_crypt.player.try_heavy()
	await _until_free(_crypt.player)
	assert_float(enemy.rules.health).is_equal(60.0)


func _place_in_front(enemy: CryptEnemy, distance: float) -> void:
	enemy.global_position = _crypt.player.global_position + _crypt.player.forward() * distance


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _until(condition: Callable, max_frames: int = 240) -> void:
	for i: int in max_frames:
		if condition.call():
			return
		await get_tree().physics_frame
	fail("Condition was not reached in %d frames" % max_frames)


func _until_free(fighter: CryptFighter) -> void:
	await _until(func() -> bool: return fighter.state == CryptFighter.State.FREE)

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


func test_player_stands_on_the_floor() -> void:
	await _frames(30)
	assert_bool(_crypt.player.is_on_floor()).is_true()
	assert_float(_crypt.player.global_position.y).is_between(-0.05, 0.1)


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


func test_drinking_heals_and_uses_one_flask() -> void:
	var player: CryptPlayer = _crypt.player
	player.rules.damage(60.0)
	player.try_drink()
	await _until_free(player)
	assert_float(player.rules.health).is_equal(85.0)
	assert_int(player.flasks).is_equal(2)


func test_enemy_hunts_and_kills_an_idle_player() -> void:
	var enemy: CryptEnemy = _crypt.enemies[0]
	_place_in_front(enemy, 6.0)
	enemy.set_physics_process(true)
	_crypt.player.rules.damage(85.0)
	await _until(func() -> bool: return _crypt.finished, 600)
	assert_int(_crypt.player.state).is_equal(CryptFighter.State.DEAD)


func test_killing_the_boss_ends_the_game() -> void:
	_crypt.boss.take_hit(9999.0, Vector3.ZERO)
	assert_bool(_crypt.finished).is_true()
	assert_bool(_crypt.boss.take_hit(1.0, Vector3.ZERO)).is_false()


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

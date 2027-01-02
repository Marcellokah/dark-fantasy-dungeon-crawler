extends GdUnitTestSuite
## Criteria 11 and 38 of docs/specs/005-combat.md, without a scene.

var _lock: LockOn


func before_test() -> void:
	_lock = LockOn.new(LockRules.new())


func _hide(seconds: float, fps: int) -> void:
	for i: int in roundi(seconds * fps):
		_lock.advance(1.0 / fps, 5.0, false)


func test_starts_only_close_and_in_sight(
		distance: float, in_sight: bool, expected: bool,
		test_parameters: Array = [[14.0, true, true], [15.0, true, true], [16.0, true, false], [14.0, false, false]]) -> void:
	assert_bool(_lock.can_start(distance, in_sight)).is_equal(expected)


func test_ends_only_far_away(
		distance: float, stays: bool, test_parameters: Array = [[16.0, true], [20.0, true], [21.0, false]]) -> void:
	_lock.start()
	_lock.advance(0.1, distance, true)
	assert_bool(_lock.active).is_equal(stays)


func test_a_wall_ends_it_after_a_second(
		seconds: float, fps: int, stays: bool,
		test_parameters: Array = [
			[0.5, 30, true], [0.5, 144, true], [1.0, 30, true], [1.0, 60, true], [1.0, 144, true],
			[1.1, 30, false], [1.1, 60, false], [1.1, 144, false],
		]) -> void:
	_lock.start()
	_hide(seconds, fps)
	assert_bool(_lock.active).is_equal(stays)


func test_seeing_the_enemy_again_starts_the_time_over() -> void:
	_lock.start()
	_hide(0.9, 60)
	_lock.advance(0.1, 5.0, true)
	_hide(0.9, 60)
	assert_bool(_lock.active).is_true()


func test_a_new_lock_forgets_the_hidden_time() -> void:
	_lock.start()
	_hide(0.9, 60)
	_lock.stop()
	_lock.start()
	_hide(0.9, 60)
	assert_bool(_lock.active).is_true()

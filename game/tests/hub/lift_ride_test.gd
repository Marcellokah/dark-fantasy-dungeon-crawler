extends GdUnitTestSuite
## Criteria 13, 14 and 18 of docs/specs/011-hub.md.

const WAITING: LiftRide.State = LiftRide.State.WAITING
const RIDING: LiftRide.State = LiftRide.State.RIDING
const RETURNING: LiftRide.State = LiftRide.State.RETURNING
const ARRIVED: LiftRide.State = LiftRide.State.ARRIVED
const FAILED: String = "The level could not be loaded."

var _lift: LiftRide
var _events: Array[String]


func before_test() -> void:
	_create(1)


func _create(players: int) -> void:
	_lift = LiftRide.new(players)
	_events = []
	_lift.load_started.connect(func() -> void: _events.append("load"))
	_lift.level_due.connect(func() -> void: _events.append("level"))
	_lift.failed.connect(func(text: String) -> void: _events.append(text))


func _start() -> void:
	_lift.step_on(0)
	assert_bool(_lift.press(0)).is_true()


func _wait(seconds: float, fps: int = 60) -> void:
	for i: int in roundi(seconds * fps):
		_lift.advance(1.0 / fps)


@warning_ignore("unused_parameter")
func test_the_descent_lasts_five_seconds_and_then_fades(fps: int, test_parameters: Array = [[30], [60], [144]]) -> void:
	_start()
	_lift.loaded()
	var frames: int = 0
	while _lift.darkness() == 0.0 and frames < 20 * fps:
		_lift.advance(1.0 / fps)
		frames += 1
	assert_float(float(frames) / fps).is_equal_approx(5.0, 0.1)
	assert_float(_lift.progress()).is_equal(1.0)
	while _lift.state == RIDING and frames < 20 * fps:
		_lift.advance(1.0 / fps)
		frames += 1
	assert_float(float(frames) / fps).is_equal_approx(5.5, 0.1)
	assert_int(_lift.state).is_equal(ARRIVED)
	assert_float(_lift.darkness()).is_equal(1.0)
	assert_array(_events).is_equal(["load", "level"])


func test_progress_and_travel_follow_the_descent() -> void:
	_wait(1.0)
	assert_float(_lift.travel()).is_equal(0.0)
	_start()
	_lift.loaded()
	_wait(2.0)
	assert_float(_lift.travel()).is_equal_approx(2.0, 0.001)
	assert_float(_lift.progress()).is_equal_approx(0.4, 0.001)


func test_a_button_starts_the_fade_at_once() -> void:
	_start()
	_lift.loaded()
	_wait(1.0)
	_lift.skip()
	_wait(0.1)
	assert_float(_lift.darkness()).is_equal_approx(0.2, 0.01)
	_wait(0.3)
	assert_int(_lift.state).is_equal(RIDING)
	_wait(0.15)
	assert_array(_events).is_equal(["load", "level"])


func test_ten_buttons_load_the_level_once() -> void:
	_start()
	_lift.loaded()
	for i: int in 10:
		assert_bool(_lift.press(0)).is_false()
		_lift.skip()
		_wait(0.1)
	assert_bool(_lift.press(0)).is_false()
	assert_array(_events).is_equal(["load", "level"])


func test_a_slow_load_makes_the_descent_longer() -> void:
	_start()
	_wait(8.0)
	assert_int(_lift.state).is_equal(RIDING)
	assert_float(_lift.darkness()).is_equal(0.0)
	assert_float(_lift.travel()).is_equal_approx(8.0, 0.001)
	assert_float(_lift.progress()).is_equal(1.0)
	_lift.loaded()
	_wait(0.1)
	assert_float(_lift.darkness()).is_equal_approx(0.2, 0.01)
	_wait(0.45)
	assert_array(_events).is_equal(["load", "level"])


func test_a_skipped_descent_is_black_until_loaded() -> void:
	_start()
	_lift.skip()
	_wait(8.0)
	assert_int(_lift.state).is_equal(RIDING)
	assert_float(_lift.darkness()).is_equal(1.0)
	_lift.loaded()
	_wait(0.05)
	assert_array(_events).is_equal(["load", "level"])


func test_a_failed_load_brings_the_lift_back_and_it_starts_again() -> void:
	_start()
	_wait(4.0)
	_lift.load_failed()
	assert_int(_lift.state).is_equal(RETURNING)
	assert_float(_lift.travel()).is_equal_approx(4.0, 0.001)
	_wait(1.0)
	# Twice as fast as it went down, and the text waits for the hall.
	assert_float(_lift.travel()).is_equal_approx(2.0, 0.01)
	assert_array(_events).is_equal(["load"])
	assert_bool(_lift.press(0)).is_false()
	_lift.skip()
	_lift.loaded()
	_lift.load_failed()
	_wait(1.05)
	assert_array(_events).is_equal(["load", FAILED])
	assert_int(_lift.state).is_equal(WAITING)
	assert_float(_lift.travel()).is_equal(0.0)
	assert_float(_lift.darkness()).is_equal(0.0)

	assert_bool(_lift.press(0)).is_true()
	_lift.loaded()
	_wait(5.6)
	assert_array(_events).is_equal(["load", FAILED, "load", "level"])


func test_an_early_failure_returns_as_quickly_as_it_went_down() -> void:
	_start()
	_wait(0.5)
	_lift.load_failed()
	_wait(0.4)
	assert_int(_lift.state).is_equal(RETURNING)
	_wait(0.15)
	assert_array(_events).is_equal(["load", FAILED])


func test_the_picture_clears_during_the_return() -> void:
	_start()
	_lift.skip()
	_wait(3.0)
	_lift.load_failed()
	assert_float(_lift.darkness()).is_equal(1.0)
	_wait(0.25)
	assert_float(_lift.darkness()).is_equal_approx(0.5, 0.01)
	_wait(0.3)
	assert_float(_lift.darkness()).is_equal(0.0)
	assert_int(_lift.state).is_equal(RETURNING)


func test_the_text_waits_until_a_black_picture_is_clear() -> void:
	_lift.timing.descent_time = 0.0
	_start()
	_lift.loaded()
	_lift.advance(0.1)
	_lift.advance(0.4)
	assert_int(_lift.state).is_equal(ARRIVED)
	# Short way down, black picture: the fade decides.
	_lift.timing.return_time = 0.1
	_lift.load_failed()
	_wait(0.4)
	assert_float(_lift.darkness()).is_equal_approx(0.2, 0.01)
	assert_array(_events).is_equal(["load", "level"])
	_wait(0.15)
	assert_array(_events).is_equal(["load", "level", FAILED])


func test_a_level_that_does_not_open_brings_the_lift_back() -> void:
	_lift.level_due.connect(func() -> void: _lift.load_failed())
	_start()
	_lift.loaded()
	_wait(5.55)
	assert_int(_lift.state).is_equal(RETURNING)
	_wait(2.1)
	assert_array(_events).is_equal(["load", "level", FAILED])


func test_a_load_that_fails_inside_the_press_is_told_in_the_next_step() -> void:
	_lift.load_started.connect(func() -> void: _lift.load_failed())
	_start()
	assert_array(_events).is_equal(["load"])
	_wait(0.05)
	assert_array(_events).is_equal(["load", FAILED])
	assert_int(_lift.state).is_equal(WAITING)


func test_results_without_a_ride_do_nothing() -> void:
	_lift.load_failed()
	_lift.loaded()
	_lift.skip()
	_wait(3.0)
	assert_int(_lift.state).is_equal(WAITING)
	assert_array(_events).is_empty()
	# An early result must not count for the next ride.
	_start()
	_wait(6.0)
	assert_int(_lift.state).is_equal(RIDING)


func test_a_lone_player_must_stand_on_the_lift() -> void:
	assert_bool(_lift.press(0)).is_false()
	_lift.step_on(0)
	assert_bool(_lift.waits_for_companion()).is_false()
	_lift.step_off(0)
	assert_bool(_lift.press(0)).is_false()
	assert_array(_events).is_empty()


@warning_ignore("unused_parameter")
func test_two_players_start_it_only_together(presser: int, test_parameters: Array = [[0], [1]]) -> void:
	_create(2)
	assert_bool(_lift.waits_for_companion()).is_false()
	_lift.step_on(presser)
	# Standing on it twice is still one player.
	_lift.step_on(presser)
	assert_bool(_lift.waits_for_companion()).is_true()
	assert_bool(_lift.press(presser)).is_false()
	assert_bool(_lift.press(1 - presser)).is_false()
	_lift.step_on(1 - presser)
	assert_bool(_lift.waits_for_companion()).is_false()
	assert_bool(_lift.press(presser)).is_true()
	assert_bool(_lift.press(1 - presser)).is_false()
	assert_array(_events).is_equal(["load"])


func test_stepping_off_makes_the_other_one_wait_again() -> void:
	_create(2)
	_lift.step_on(0)
	_lift.step_on(1)
	_lift.step_off(0)
	assert_bool(_lift.waits_for_companion()).is_true()
	assert_bool(_lift.press(1)).is_false()
	# The other player left the game.
	_lift.players = 1
	assert_bool(_lift.waits_for_companion()).is_false()
	assert_bool(_lift.press(0)).is_false()
	assert_bool(_lift.press(1)).is_true()


func test_nobody_is_waited_for_during_the_ride() -> void:
	_create(2)
	_lift.step_on(0)
	_lift.step_on(1)
	_lift.press(0)
	_lift.step_off(1)
	assert_bool(_lift.waits_for_companion()).is_false()
	assert_int(_lift.state).is_equal(RIDING)


func test_the_texts_are_the_ones_of_the_specification() -> void:
	assert_str(LiftRide.COMPANION_TEXT).is_equal("Waiting for your companion")
	assert_str(LaunchSequence.LOAD_FAILED_TEXT).is_equal(FAILED)

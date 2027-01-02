extends GdUnitTestSuite

const FRAME: float = 1.0 / 60.0

var _launch: LaunchSequence
var _finished: int = 0


func before_test() -> void:
	_finished = 0
	_launch = LaunchSequence.new()
	_launch.finished.connect(func() -> void: _finished += 1)


@warning_ignore("unused_parameter")
func test_flight_lasts_as_long_as_asked(seconds: float, test_parameters: Array = [[5.0], [2.0]]) -> void:
	_launch.start(seconds, 0.5)
	var flown: float = 0.0
	while _launch.state == LaunchSequence.State.FLYING:
		_launch.advance(FRAME)
		flown += FRAME
	assert_float(flown).is_equal_approx(seconds, 0.1)
	assert_float(_launch.flight()).is_equal(1.0)
	while _launch.state != LaunchSequence.State.DONE:
		_launch.advance(FRAME)
		flown += FRAME
	assert_float(flown).is_equal_approx(seconds + 0.5, 0.1)
	assert_int(_finished).is_equal(1)


func test_skip_starts_the_fade_at_once_and_finishes_once() -> void:
	_launch.start(5.0, 0.5)
	_launch.advance(1.0)
	_launch.skip()
	assert_int(_launch.state).is_equal(LaunchSequence.State.FADING)
	_launch.advance(0.1)
	assert_float(_launch.darkness()).is_equal_approx(0.2, 0.001)
	_launch.skip()
	for i: int in 10:
		_launch.advance(0.1)
		_launch.skip()
	assert_int(_finished).is_equal(1)
	assert_float(_launch.darkness()).is_equal(1.0)


func test_only_the_first_start_counts() -> void:
	assert_bool(_launch.start(5.0, 0.5)).is_true()
	for i: int in 9:
		assert_bool(_launch.start(2.0, 0.5)).is_false()
	_launch.advance(3.0)
	assert_int(_launch.state).is_equal(LaunchSequence.State.FLYING)


func test_one_long_frame_still_finishes_once() -> void:
	_launch.start(5.0, 0.5)
	_launch.advance(60.0)
	_launch.advance(60.0)
	assert_int(_finished).is_equal(1)


func test_nothing_moves_before_start() -> void:
	_launch.advance(10.0)
	_launch.skip()
	assert_int(_launch.state).is_equal(LaunchSequence.State.IDLE)
	assert_float(_launch.flight()).is_equal(0.0)
	assert_float(_launch.darkness()).is_equal(0.0)


func test_a_held_flight_goes_on_and_then_fades_from_the_start() -> void:
	_launch.held = true
	_launch.start(5.0, 0.5)
	_wait(7.0)
	assert_int(_launch.state).is_equal(LaunchSequence.State.FLYING)
	assert_float(_launch.darkness()).is_equal(0.0)
	assert_float(_launch.flown()).is_equal_approx(7.0, 0.001)
	_launch.held = false
	# The two extra seconds do not count as fade.
	_launch.advance(0.1)
	assert_float(_launch.darkness()).is_equal_approx(0.2, 0.001)
	_wait(0.45)
	assert_int(_finished).is_equal(1)


func test_a_held_launch_stays_black_after_a_skip() -> void:
	_launch.held = true
	_launch.start(5.0, 0.5)
	_launch.skip()
	_wait(3.0)
	assert_float(_launch.darkness()).is_equal(1.0)
	assert_int(_finished).is_equal(0)
	_launch.held = false
	_launch.advance(FRAME)
	assert_int(_finished).is_equal(1)


func test_a_flight_without_end_fade_still_fades_when_skipped() -> void:
	_launch.fades_only_when_skipped = true
	_launch.start(2.0, 0.5)
	_wait(2.05)
	assert_int(_finished).is_equal(1)
	assert_float(_launch.darkness()).is_equal(0.0)

	_launch = LaunchSequence.new()
	_launch.fades_only_when_skipped = true
	_launch.start(2.0, 0.5)
	_launch.skip()
	_wait(0.4)
	assert_int(_launch.state).is_equal(LaunchSequence.State.FADING)
	assert_float(_launch.darkness()).is_equal_approx(0.8, 0.001)
	_wait(0.15)
	assert_int(_launch.state).is_equal(LaunchSequence.State.DONE)
	assert_float(_launch.darkness()).is_equal(1.0)


func _wait(seconds: float) -> void:
	for i: int in roundi(seconds / FRAME):
		_launch.advance(FRAME)

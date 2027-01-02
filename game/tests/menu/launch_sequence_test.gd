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

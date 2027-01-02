extends GdUnitTestSuite
## Criterion 3 and the entrance half of criterion 1 of docs/specs/011-hub.md.

const AWAKENING: HubArrival.State = HubArrival.State.AWAKENING
const CHANGING: HubArrival.State = HubArrival.State.CHANGING
const ENTERING: HubArrival.State = HubArrival.State.ENTERING
const DONE: HubArrival.State = HubArrival.State.DONE

var _arrival: HubArrival
var _events: Array[String]


func before_test() -> void:
	_arrival = HubArrival.new()
	_events = []
	_arrival.load_started.connect(func() -> void: _events.append("load"))
	_arrival.hub_due.connect(func() -> void: _events.append("hub"))
	_arrival.control_given.connect(func() -> void: _events.append("control"))
	_arrival.failed.connect(func(text: String) -> void: _events.append(text))


func _wait(seconds: float, fps: int = 60) -> void:
	for i: int in roundi(seconds * fps):
		_arrival.advance(1.0 / fps)


func _seconds_until(state: HubArrival.State, fps: int = 60) -> float:
	var frames: int = 0
	while _arrival.state != state and frames < 20 * fps:
		_arrival.advance(1.0 / fps)
		frames += 1
	return float(frames) / fps


@warning_ignore("unused_parameter")
func test_control_comes_four_seconds_after_the_death_text(fps: int, test_parameters: Array = [[30], [60], [144]]) -> void:
	_arrival.hub_due.connect(func() -> void: _arrival.enter())
	assert_bool(_arrival.awaken()).is_true()
	_arrival.loaded()
	var awake: float = _seconds_until(ENTERING, fps)
	assert_float(awake).is_equal_approx(2.0, 0.1)
	assert_float(awake + _seconds_until(DONE, fps)).is_equal_approx(4.0, 0.2)
	assert_array(_events).is_equal(["load", "hub", "control"])


func test_the_picture_stays_clear_without_a_button() -> void:
	_arrival.hub_due.connect(func() -> void: _arrival.enter())
	_arrival.awaken()
	_arrival.loaded()
	for i: int in 300:
		_arrival.advance(1.0 / 60.0)
		assert_float(_arrival.darkness()).is_equal(0.0)
	assert_int(_arrival.state).is_equal(DONE)


func test_progress_runs_once_through_each_phase() -> void:
	assert_float(_arrival.progress()).is_equal(0.0)
	_arrival.awaken()
	_arrival.loaded()
	_wait(1.0)
	assert_float(_arrival.progress()).is_equal_approx(0.5, 0.01)
	_seconds_until(CHANGING)
	assert_float(_arrival.progress()).is_equal(1.0)
	_arrival.enter()
	assert_float(_arrival.progress()).is_equal(0.0)
	_wait(1.0)
	assert_float(_arrival.progress()).is_equal_approx(0.5, 0.01)
	_seconds_until(DONE)
	assert_float(_arrival.progress()).is_equal(1.0)


func test_from_the_menu_only_the_shorter_entrance_plays() -> void:
	assert_bool(_arrival.enter()).is_true()
	assert_float(_seconds_until(DONE)).is_equal_approx(1.5, 0.1)
	assert_array(_events).is_equal(["control"])


func test_a_button_in_the_awakening_skips_the_entrance_too() -> void:
	_arrival.awaken()
	_arrival.loaded()
	_wait(1.0)
	_arrival.skip()
	_wait(0.1)
	assert_float(_arrival.darkness()).is_equal_approx(0.2, 0.01)
	_wait(0.3)
	assert_array(_events).is_equal(["load"])
	_wait(0.15)
	assert_array(_events).is_equal(["load", "hub"])
	assert_float(_arrival.darkness()).is_equal(1.0)
	_arrival.enter()
	assert_int(_arrival.state).is_equal(DONE)
	assert_float(_arrival.darkness()).is_equal(0.0)
	assert_array(_events).is_equal(["load", "hub", "control"])


func test_a_button_in_the_entrance_fades_and_then_gives_control() -> void:
	_arrival.enter()
	_wait(0.5)
	_arrival.skip()
	_wait(0.1)
	assert_float(_arrival.darkness()).is_equal_approx(0.2, 0.01)
	_wait(0.3)
	assert_array(_events).is_empty()
	_wait(0.15)
	assert_array(_events).is_equal(["control"])
	assert_float(_arrival.darkness()).is_equal(0.0)


func test_ten_buttons_load_and_give_control_once() -> void:
	_arrival.hub_due.connect(func() -> void: _arrival.enter())
	_arrival.awaken()
	_arrival.loaded()
	for i: int in 10:
		_arrival.skip()
		assert_bool(_arrival.awaken()).is_false()
		assert_bool(_arrival.enter()).is_false()
		_wait(0.1)
	assert_array(_events).is_equal(["load", "hub", "control"])


func test_the_awakening_goes_on_until_the_hub_is_loaded() -> void:
	_arrival.awaken()
	_wait(5.0)
	assert_int(_arrival.state).is_equal(AWAKENING)
	assert_float(_arrival.darkness()).is_equal(0.0)
	_arrival.loaded()
	_wait(0.05)
	assert_int(_arrival.state).is_equal(CHANGING)


func test_a_skipped_awakening_is_black_until_the_hub_is_loaded() -> void:
	_arrival.awaken()
	_arrival.skip()
	_wait(3.0)
	assert_int(_arrival.state).is_equal(AWAKENING)
	assert_float(_arrival.darkness()).is_equal(1.0)
	_arrival.loaded()
	_wait(0.05)
	assert_array(_events).is_equal(["load", "hub"])


func test_a_failed_load_is_told_and_can_be_tried_again() -> void:
	_arrival.awaken()
	_arrival.skip()
	_wait(1.0)
	_arrival.load_failed()
	_arrival.load_failed()
	assert_array(_events).is_equal(["load", "The level could not be loaded."])
	assert_float(_arrival.darkness()).is_equal(0.0)
	assert_bool(_arrival.awaken()).is_true()
	_wait(1.0)
	assert_float(_arrival.darkness()).is_equal(0.0)


func test_a_hub_that_loads_but_does_not_open_is_a_failure_too() -> void:
	_arrival.hub_due.connect(func() -> void: _arrival.load_failed())
	_arrival.awaken()
	_arrival.loaded()
	_wait(2.5)
	assert_array(_events).is_equal(["load", "hub", "The level could not be loaded."])
	assert_int(_arrival.state).is_equal(HubArrival.State.IDLE)


func test_late_load_results_do_not_disturb_the_entrance() -> void:
	_arrival.enter()
	_arrival.loaded()
	_arrival.load_failed()
	assert_int(_arrival.state).is_equal(ENTERING)
	_seconds_until(DONE)
	_arrival.load_failed()
	assert_array(_events).is_equal(["control"])

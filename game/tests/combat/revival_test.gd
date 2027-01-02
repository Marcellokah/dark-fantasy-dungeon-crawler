extends GdUnitTestSuite
## Criteria 20 and 21 of docs/specs/005-combat.md.

const MAX_HEALTH: StatModifier.Stat = StatModifier.Stat.MAX_HEALTH
const FRAME_RATES: Array[int] = [30, 60, 144]

var _sheet: StatSheet
var _health: Health
var _revival: Revival
var _events: Array[String]


func before_test() -> void:
	_create()


func _create() -> void:
	_sheet = StatSheet.new({MAX_HEALTH: 120.0})
	_health = Health.new(_sheet)
	_revival = Revival.new(_sheet, _health)
	_events = []
	_revival.fell.connect(func() -> void: _events.append("fell"))
	_revival.revived.connect(func() -> void: _events.append("revived"))
	_revival.died.connect(func() -> void: _events.append("died"))


func _fall() -> void:
	_health.hit(1000.0)


func _wait(seconds: float, fps: int = 60) -> void:
	for i: int in roundi(seconds * fps):
		_revival.advance(1.0 / fps)


func _help(seconds: float, fps: int = 60, distance: float = 1.0) -> void:
	for i: int in roundi(seconds * fps):
		_revival.advance(1.0 / fps, true, distance)


func _assert_health(current: int, maximum: int) -> void:
	assert_int(_health.current).is_equal(current)
	assert_int(_health.maximum()).is_equal(maximum)


func _assert_state(state: Revival.State) -> void:
	assert_int(_revival.state).is_equal(state)


func test_each_revival_lowers_the_maximum_up_to_the_limit() -> void:
	var expected: Array[Vector2i] = [Vector2i(38, 96), Vector2i(28, 72), Vector2i(19, 48), Vector2i(19, 48)]
	for health: Vector2i in expected:
		_fall()
		_help(3.0)
		_assert_state(Revival.State.STANDING)
		_assert_health(health.x, health.y)
	_revival.rest()
	_assert_health(19, 120)


func test_the_penalty_starts_over_after_the_rest_room() -> void:
	for i: int in 2:
		_fall()
		_help(3.0)
	_revival.rest()
	assert_int(_revival.count).is_equal(0)
	_fall()
	_help(3.0)
	_assert_health(38, 96)


func test_the_penalty_adds_up_with_other_percentages_and_leaves_them_alone() -> void:
	_sheet.add(&"food", [StatModifier.percent(MAX_HEALTH, 0.15)])
	_fall()
	_help(3.0)
	_assert_health(45, 114)
	_revival.rest()
	_assert_health(45, 138)


func test_falls_only_at_zero_health() -> void:
	_health.hit(119.0)
	_assert_state(Revival.State.STANDING)
	_health.hit(1.0)
	_assert_state(Revival.State.DOWN)
	assert_float(_revival.time_left).is_equal(30.0)
	_health.hit(10.0)
	assert_array(_events).is_equal(["fell"])


func test_hits_on_the_ground_do_not_restart_the_time() -> void:
	_fall()
	_wait(20.0)
	_health.hit(10.0)
	_wait(10.0)
	_assert_state(Revival.State.DEAD)


func test_dies_after_thirty_seconds_at_every_frame_rate() -> void:
	for fps: int in FRAME_RATES:
		_create()
		_fall()
		_wait(30.0 - 1.0 / fps, fps)
		_assert_state(Revival.State.DOWN)
		_revival.advance(1.0 / fps)
		_assert_state(Revival.State.DEAD)
		assert_float(_revival.time_left).is_equal(0.0)
		_help(4.0, fps)
		_wait(31.0, fps)
		_assert_state(Revival.State.DEAD)
		assert_array(_events).is_equal(["fell", "died"])


func test_is_revived_after_three_seconds_at_every_frame_rate() -> void:
	for fps: int in FRAME_RATES:
		_create()
		_fall()
		_help(3.0 - 1.0 / fps, fps)
		_assert_state(Revival.State.DOWN)
		_assert_health(0, 120)
		_revival.advance(1.0 / fps, true, 1.0)
		_assert_state(Revival.State.STANDING)
		_help(4.0, fps)
		_wait(31.0, fps)
		_assert_health(38, 96)
		assert_array(_events).is_equal(["fell", "revived"])


func test_a_hit_on_the_helper_starts_the_revival_over() -> void:
	_fall()
	_help(2.0)
	assert_float(_revival.progress).is_equal_approx(2.0, 0.001)
	_revival.interrupt()
	_help(2.9)
	_assert_state(Revival.State.DOWN)
	_help(0.1)
	_assert_state(Revival.State.STANDING)


func test_letting_go_starts_the_revival_over() -> void:
	_fall()
	_help(2.0)
	_wait(1.0 / 60.0)
	_help(2.9)
	_assert_state(Revival.State.DOWN)
	_help(0.1)
	_assert_state(Revival.State.STANDING)


func test_standing_close_without_the_button_does_not_help() -> void:
	_fall()
	for i: int in 30:
		_revival.advance(1.0, false, 1.0)
	_assert_state(Revival.State.DEAD)


func test_walking_away_starts_the_revival_over() -> void:
	_fall()
	_help(2.0)
	_help(1.0 / 60.0, 60, 2.01)
	assert_float(_revival.progress).is_equal(0.0)
	assert_float(_revival.time_left).is_less(30.0)
	_help(2.9)
	_assert_state(Revival.State.DOWN)


func test_helps_from_two_metres_but_not_from_farther() -> void:
	_fall()
	_help(4.0, 60, 2.01)
	_assert_state(Revival.State.DOWN)
	_help(3.0, 60, 2.0)
	_assert_state(Revival.State.STANDING)


func test_the_time_stands_still_during_the_revival_and_goes_on_afterwards() -> void:
	_fall()
	_wait(20.0)
	for i: int in 10:
		_help(2.0)
		_revival.interrupt()
	assert_float(_revival.time_left).is_equal_approx(10.0, 0.001)
	_wait(9.9)
	_assert_state(Revival.State.DOWN)
	_wait(0.1)
	_assert_state(Revival.State.DEAD)


func test_help_in_the_step_where_the_time_runs_out_still_counts() -> void:
	for fps: int in FRAME_RATES:
		_create()
		_fall()
		_wait(30.0 - 1.0 / fps, fps)
		_help(3.0, fps)
		_assert_state(Revival.State.STANDING)
		assert_array(_events).is_equal(["fell", "revived"])


func test_the_revival_wins_when_both_times_end_in_one_step() -> void:
	_fall()
	_wait(29.0)
	_revival.advance(3.0, true, 1.0)
	_assert_state(Revival.State.STANDING)
	assert_array(_events).is_equal(["fell", "revived"])


func test_every_fall_gets_the_full_time_and_a_new_revival() -> void:
	_fall()
	_wait(25.0)
	_help(3.0)
	_fall()
	assert_float(_revival.time_left).is_equal(30.0)
	_help(2.9)
	_assert_state(Revival.State.DOWN)
	_help(0.1)
	_assert_state(Revival.State.STANDING)


func test_listeners_to_the_health_already_see_the_player_standing() -> void:
	var seen: Array[Revival.State] = []
	# Connected before the revival rules, so it is told first.
	_health = Health.new(_sheet)
	_health.changed.connect(func() -> void:
		if _health.current > 0:
			seen.append(_revival.state))
	_revival = Revival.new(_sheet, _health)
	_fall()
	_help(3.0)
	assert_array(seen).is_equal([Revival.State.STANDING])


func test_a_refill_ends_the_fall_even_after_death() -> void:
	_fall()
	_wait(30.0)
	_health.refill()
	_assert_state(Revival.State.STANDING)
	_fall()
	_assert_state(Revival.State.DOWN)
	assert_float(_revival.time_left).is_equal(30.0)


func test_resting_on_the_ground_does_not_revive() -> void:
	_fall()
	_revival.rest()
	_assert_state(Revival.State.DOWN)
	_assert_health(0, 120)


func test_the_numbers_can_be_tuned() -> void:
	var rules: RevivalRules = RevivalRules.new()
	rules.down_time = 5.0
	rules.revive_time = 1.0
	rules.reach = 4.0
	rules.health_penalty = 0.5
	rules.max_health_penalty = 0.5
	rules.revived_health = 1.0
	_revival = Revival.new(_sheet, _health, rules)
	_fall()
	assert_float(_revival.time_left).is_equal(5.0)
	_help(1.0, 60, 4.0)
	_assert_health(60, 60)

extends GdUnitTestSuite
## Criteria 1, 2, 4, 28 and 29 of docs/specs/005-combat.md.

const LIGHT: CombatAction = preload("res://src/combat/actions/light_attack.tres")
const HEAVY: CombatAction = preload("res://src/combat/actions/heavy_attack.tres")
const ROLL: CombatAction = preload("res://src/combat/actions/roll.tres")
const PARRY: CombatAction = preload("res://src/combat/actions/parry.tres")
const LIGHT_RECOVERY_START: float = 0.4

var _stamina: Stamina
var _runner: ActionRunner
var _log: Array[String] = []


func before_test() -> void:
	_log.clear()
	_stamina = Stamina.new(StatSheet.new({
		StatModifier.Stat.MAX_STAMINA: 100.0,
		StatModifier.Stat.STAMINA_REGEN: 40.0,
	}))
	_runner = ActionRunner.new(_stamina)
	_runner.started.connect(func(action: CombatAction) -> void: _log.append("start " + action.id))
	_runner.finished.connect(func(action: CombatAction) -> void: _log.append("finish " + action.id))


func _run(seconds: float, fps: int = 100) -> void:
	for i: int in roundi(seconds * fps):
		_runner.advance(1.0 / fps)


func _assert_stamina(expected: float) -> void:
	assert_float(_stamina.current).is_equal_approx(expected, 0.01)


func _assert_times(action: CombatAction, windup: float, active: float, recovery: float) -> void:
	assert_float(action.windup).is_equal_approx(windup, 0.0001)
	assert_float(action.active).is_equal_approx(active, 0.0001)
	assert_float(action.recovery).is_equal_approx(recovery, 0.0001)


func test_action_times_match_the_specification() -> void:
	assert_float(LIGHT.duration()).is_equal_approx(0.75, 0.0001)
	assert_float(HEAVY.duration()).is_equal_approx(1.4, 0.0001)
	assert_float(ROLL.duration()).is_equal_approx(0.65, 0.0001)
	assert_float(PARRY.duration()).is_equal_approx(0.7, 0.0001)
	_assert_times(LIGHT, 0.3, 0.1, 0.35)
	_assert_times(HEAVY, 0.65, 0.15, 0.6)
	# No damage between 0.05 and 0.40 s, and parrying between 0.08 and 0.28 s.
	_assert_times(ROLL, 0.05, 0.35, 0.25)
	_assert_times(PARRY, 0.08, 0.2, 0.42)
	assert_array([LIGHT.stamina_cost, HEAVY.stamina_cost, ROLL.stamina_cost, PARRY.stamina_cost]) \
			.is_equal([18.0, 30.0, 22.0, 10.0])


func test_light_attack_costs_stamina_that_refills_after_a_pause() -> void:
	assert_bool(_runner.request(LIGHT)).is_true()
	_assert_stamina(82.0)
	_run(0.75)
	assert_bool(_runner.is_busy()).is_false()
	_run(0.5)
	_assert_stamina(82.0)
	_run(0.6)
	_assert_stamina(100.0)


func test_roll_works_with_little_stamina_but_never_goes_below_zero() -> void:
	_stamina.spend(95.0)
	assert_bool(_runner.request(ROLL)).is_true()
	_assert_stamina(0.0)


func test_nothing_with_a_cost_starts_at_zero_stamina(
		action: CombatAction, test_parameters: Array = [[LIGHT], [HEAVY], [ROLL], [PARRY]]) -> void:
	_stamina.spend(100.0)
	assert_bool(_runner.request(action)).is_false()
	assert_bool(_runner.is_busy()).is_false()


func test_a_free_action_starts_at_zero_stamina() -> void:
	_stamina.spend(100.0)
	var free: CombatAction = LIGHT.duplicate()
	free.stamina_cost = 0.0
	assert_bool(_runner.request(free)).is_true()


func test_phases_follow_each_other() -> void:
	assert_int(_runner.phase()).is_equal(ActionRunner.Phase.IDLE)
	_runner.request(LIGHT)
	_run(0.29)
	assert_int(_runner.phase()).is_equal(ActionRunner.Phase.WINDUP)
	_run(0.01)
	assert_int(_runner.phase()).is_equal(ActionRunner.Phase.ACTIVE)
	_run(0.10)
	assert_int(_runner.phase()).is_equal(ActionRunner.Phase.RECOVERY)
	_run(0.35)
	assert_int(_runner.phase()).is_equal(ActionRunner.Phase.IDLE)


func test_roll_during_windup_is_lost() -> void:
	_runner.request(LIGHT)
	_run(0.1)
	assert_bool(_runner.request(ROLL)).is_false()
	_run(0.65)
	assert_array(_log).is_equal(["start light", "finish light"])


func test_roll_in_the_second_half_of_recovery_starts_at_once() -> void:
	_runner.request(LIGHT)
	_run(LIGHT_RECOVERY_START + 0.2)
	assert_bool(_runner.request(ROLL)).is_true()
	assert_object(_runner.current).is_same(ROLL)
	assert_array(_log).is_equal(["start light", "finish light", "start roll"])


func test_an_attack_does_not_cut_recovery_short() -> void:
	_runner.request(LIGHT)
	_run(LIGHT_RECOVERY_START + 0.2)
	assert_bool(_runner.request(HEAVY)).is_false()
	assert_object(_runner.current).is_same(LIGHT)


func test_a_roll_is_not_cut_short_by_another_roll() -> void:
	_runner.request(ROLL)
	_run(0.6)
	assert_bool(_runner.request(ROLL)).is_false()
	_run(0.04)
	assert_array(_log).is_equal(["start roll"])


func test_a_late_press_starts_right_after_recovery() -> void:
	_runner.request(LIGHT)
	_run(LIGHT_RECOVERY_START + 0.2)
	_runner.request(LIGHT)
	_run(0.14)
	assert_array(_log).is_equal(["start light"])
	_run(0.02)
	assert_array(_log).is_equal(["start light", "finish light", "start light"])
	assert_float(_runner.elapsed).is_equal_approx(0.01, 0.0001)


func test_a_press_too_early_is_lost() -> void:
	_runner.request(LIGHT)
	_run(LIGHT_RECOVERY_START + 0.05)
	_runner.request(LIGHT)
	_run(0.5)
	assert_array(_log).is_equal(["start light", "finish light"])


func test_an_early_roll_starts_at_half_recovery(
		fps: int, test_parameters: Array = [[30], [60], [100], [144]]) -> void:
	_runner.request(LIGHT)
	_runner.advance(LIGHT_RECOVERY_START + 0.1)
	_runner.request(ROLL)
	_runner.advance(0.07)
	assert_object(_runner.current).is_same(LIGHT)
	# The roll starts 0.005 s into this step, whatever the length of the step is.
	_runner.advance(1.0 / fps)
	assert_object(_runner.current).is_same(ROLL)
	assert_float(_runner.elapsed).is_equal_approx(1.0 / fps - 0.005, 0.0001)


func test_the_last_early_press_wins() -> void:
	_runner.request(LIGHT)
	_run(LIGHT_RECOVERY_START + 0.16)
	_runner.request(LIGHT)
	_runner.request(ROLL)
	_run(0.05)
	assert_object(_runner.current).is_same(ROLL)


func test_a_lost_press_keeps_the_remembered_one() -> void:
	_runner.request(LIGHT)
	_run(LIGHT_RECOVERY_START + 0.1)
	_runner.request(ROLL)
	_runner.request(LIGHT)
	_run(0.1)
	assert_object(_runner.current).is_same(ROLL)


func test_a_remembered_press_needs_stamina_when_it_starts() -> void:
	_stamina.spend(90.0)
	_runner.request(LIGHT)
	_run(LIGHT_RECOVERY_START + 0.2)
	_runner.request(LIGHT)
	_run(2.0)
	assert_array(_log).is_equal(["start light", "finish light"])


func test_interrupting_ends_the_action_and_forgets_the_press() -> void:
	_runner.request(LIGHT)
	_run(LIGHT_RECOVERY_START + 0.2)
	_runner.request(LIGHT)
	_runner.interrupt()
	assert_bool(_runner.is_busy()).is_false()
	_run(1.0)
	assert_array(_log).is_equal(["start light"])


func test_stamina_refills_slower_behind_a_raised_shield(
		raised: bool, expected: float, test_parameters: Array = [[false, 90.0], [true, 70.0]]) -> void:
	_stamina.spend(32.0)
	_runner.request(LIGHT)
	_run(0.75)
	_assert_stamina(50.0)
	_stamina.shield_held = raised
	_run(1.6)
	_assert_stamina(expected)


func test_stamina_does_not_refill_during_a_long_action() -> void:
	_runner.request(HEAVY)
	_run(1.4)
	_assert_stamina(70.0)
	_run(0.59)
	_assert_stamina(70.0)


func test_results_do_not_depend_on_the_frame_rate(
		fps: int, test_parameters: Array = [[10], [30], [60], [144]]) -> void:
	_stamina.spend(50.0)
	_runner.request(LIGHT)
	_run(2.0, fps)
	# 0.75 s action, 0.6 s pause, then 0.65 s at 40 per second.
	_assert_stamina(32.0 + 26.0)


func test_pausing_stops_the_action_and_the_stamina() -> void:
	_runner.request(LIGHT)
	_run(0.2)
	_runner.paused = true
	_run(5.0)
	assert_float(_runner.elapsed).is_equal_approx(0.2, 0.0001)
	_runner.paused = false
	_run(0.55)
	_runner.paused = true
	_run(5.0)
	_assert_stamina(82.0)


func test_an_enemy_needs_no_stamina() -> void:
	var enemy: ActionRunner = ActionRunner.new()
	assert_bool(enemy.request(HEAVY)).is_true()
	enemy.advance(2.0)
	assert_bool(enemy.is_busy()).is_false()


func test_listeners_already_see_the_cancelling_action() -> void:
	var seen: Array[CombatAction] = []
	_runner.finished.connect(func(_done: CombatAction) -> void: seen.append(_runner.current))
	_runner.request(LIGHT)
	_run(LIGHT_RECOVERY_START + 0.2)
	_runner.request(ROLL)
	assert_array(seen).is_equal([ROLL])
	_run(0.65)
	assert_array(seen).is_equal([ROLL, null])


func test_roll_also_cancels_a_heavy_attack() -> void:
	_runner.request(HEAVY)
	_run(0.3)
	assert_bool(_runner.request(ROLL)).is_false()
	_run(0.8)
	assert_array(_log).is_equal(["start heavy"])
	assert_bool(_runner.request(ROLL)).is_true()
	assert_object(_runner.current).is_same(ROLL)


func test_only_a_roll_cuts_recovery_short() -> void:
	_runner.request(LIGHT)
	_run(LIGHT_RECOVERY_START + 0.2)
	assert_bool(_runner.request(PARRY)).is_false()
	assert_object(_runner.current).is_same(LIGHT)


func test_an_immediate_roll_forgets_the_remembered_press() -> void:
	_runner.request(LIGHT)
	_run(0.56)
	_runner.request(LIGHT)
	_run(0.02)
	assert_bool(_runner.request(ROLL)).is_true()
	_run(1.5)
	assert_array(_log).is_equal(["start light", "finish light", "start roll", "finish roll"])


func test_a_press_is_remembered_for_exactly_the_buffer_time(
		pressed_at: float, starts: int, test_parameters: Array = [[0.549, 1], [0.55, 2]]) -> void:
	_runner.request(LIGHT)
	_runner.advance(pressed_at)
	_runner.request(LIGHT)
	_runner.advance(0.3)
	assert_int(_log.count("start light")).is_equal(starts)


func test_interrupting_while_an_action_is_cancelled_starts_nothing() -> void:
	_runner.finished.connect(func(_done: CombatAction) -> void: _runner.interrupt())
	_runner.request(LIGHT)
	_run(LIGHT_RECOVERY_START + 0.2)
	assert_bool(_runner.request(ROLL)).is_false()
	assert_bool(_runner.is_busy()).is_false()
	assert_array(_log).is_equal(["start light", "finish light"])


func test_interrupting_while_a_remembered_roll_takes_over_starts_nothing() -> void:
	_runner.finished.connect(func(_done: CombatAction) -> void: _runner.interrupt())
	_runner.request(LIGHT)
	_run(LIGHT_RECOVERY_START + 0.1)
	_runner.request(ROLL)
	_run(0.5)
	assert_bool(_runner.is_busy()).is_false()
	assert_array(_log).is_equal(["start light", "finish light"])


func test_a_heavy_attack_cannot_be_cancelled_just_before_the_limit() -> void:
	_runner.request(HEAVY)
	_run(1.05)
	assert_bool(_runner.request(ROLL)).is_false()
	assert_object(_runner.current).is_same(HEAVY)


func test_restarting_while_an_action_is_cancelled_counts_once() -> void:
	_runner.request(LIGHT)
	_run(LIGHT_RECOVERY_START + 0.2)
	_runner.finished.connect(
			func(_done: CombatAction) -> void:
				_runner.interrupt()
				_runner.request(ROLL),
			CONNECT_ONE_SHOT)
	_runner.request(ROLL)
	assert_array(_log).is_equal(["start light", "finish light", "start roll"])
	_assert_stamina(60.0)


func test_stagger_interrupts_and_blocks_for_its_time(
		fps: int, test_parameters: Array = [[10], [60], [144]]) -> void:
	_runner.request(LIGHT)
	_runner.advance(0.1)
	_runner.stagger(0.5)
	assert_bool(_runner.is_busy()).is_false()
	assert_bool(_runner.request(LIGHT)).is_false()
	_runner.advance(0.35)
	assert_bool(_runner.request(ROLL)).is_false()
	# The remembered roll starts when the stagger ends, 0.15 s from here.
	_run(0.5, fps)
	assert_object(_runner.current).is_same(ROLL)
	assert_float(_runner.elapsed).is_equal_approx(0.35, 0.02)


func test_stamina_refills_during_a_stagger() -> void:
	_stamina.spend(50.0)
	_runner.stagger(1.0)
	_runner.advance(1.0)
	_assert_stamina(66.0)


func test_advance_returns_the_unused_time() -> void:
	assert_float(_runner.advance(0.1)).is_equal_approx(0.1, 0.0001)
	_runner.request(LIGHT)
	assert_float(_runner.advance(0.5)).is_equal(0.0)
	assert_float(_runner.advance(0.3)).is_equal_approx(0.05, 0.0001)
	_runner.stagger(0.2)
	assert_float(_runner.advance(0.1)).is_equal(0.0)
	assert_float(_runner.advance(0.3)).is_equal_approx(0.2, 0.0001)


func test_phase_time_left() -> void:
	assert_float(_runner.phase_time_left()).is_equal(0.0)
	_runner.request(LIGHT)
	_run(0.1)
	assert_float(_runner.phase_time_left()).is_equal_approx(0.2, 0.0001)
	_run(0.25)
	assert_float(_runner.phase_time_left()).is_equal_approx(0.05, 0.0001)
	_run(0.1)
	assert_float(_runner.phase_time_left()).is_equal_approx(0.3, 0.0001)


func test_forgetting_the_remembered_press_keeps_the_running_action() -> void:
	_runner.request(LIGHT)
	_run(0.65)
	_runner.request(LIGHT)
	_runner.forget_request()
	_run(0.05)
	assert_object(_runner.current).is_same(LIGHT)
	_run(0.3)
	assert_array(_log).is_equal(["start light", "finish light"])

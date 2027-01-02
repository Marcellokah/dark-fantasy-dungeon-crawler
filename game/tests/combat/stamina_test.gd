extends GdUnitTestSuite
## Criterion 30 of docs/specs/005-combat.md and the stamina rules around it.

const MAX_STAMINA: StatModifier.Stat = StatModifier.Stat.MAX_STAMINA

var _sheet: StatSheet
var _stamina: Stamina


func before_test() -> void:
	_sheet = StatSheet.new({MAX_STAMINA: 100.0, StatModifier.Stat.STAMINA_REGEN: 40.0})
	_stamina = Stamina.new(_sheet)
	_stamina.moving = true


func _run(seconds: float, fps: int = 60) -> void:
	for i: int in roundi(seconds * fps):
		_stamina.advance(1.0 / fps)


func _assert_stamina(expected: float) -> void:
	assert_float(_stamina.current).is_equal_approx(expected, 0.01)


func test_sprint_ends_when_stamina_runs_out(
		fps: int, test_parameters: Array = [[30], [60], [144]]) -> void:
	_stamina.spend(76.0)
	_stamina.sprint_held = true
	_run(1.9, fps)
	assert_bool(_stamina.is_sprinting()).is_true()
	_run(0.1, fps)
	_assert_stamina(0.0)
	assert_bool(_stamina.is_sprinting()).is_false()


func test_sprint_needs_a_new_press_after_running_out() -> void:
	_stamina.spend(76.0)
	_stamina.sprint_held = true
	_run(4.0)
	assert_bool(_stamina.is_sprinting()).is_false()
	_assert_stamina(56.0)
	_stamina.sprint_held = false
	_stamina.sprint_held = true
	assert_bool(_stamina.is_sprinting()).is_true()


func test_a_press_at_zero_does_not_start_a_sprint_later() -> void:
	_stamina.spend(100.0)
	_stamina.sprint_held = true
	_run(1.0)
	assert_bool(_stamina.is_sprinting()).is_false()


func test_stopping_for_a_moment_needs_no_new_press() -> void:
	_stamina.sprint_held = true
	_stamina.moving = false
	_run(1.0)
	_assert_stamina(100.0)
	_stamina.moving = true
	assert_bool(_stamina.is_sprinting()).is_true()


func test_shield_is_stronger_than_sprint() -> void:
	_stamina.sprint_held = true
	_stamina.shield_held = true
	_run(2.0)
	assert_bool(_stamina.is_sprinting()).is_false()
	_assert_stamina(100.0)


func test_no_sprint_during_an_action_but_it_continues_after() -> void:
	var runner: ActionRunner = ActionRunner.new(_stamina)
	_stamina.sprint_held = true
	assert_bool(_stamina.is_sprinting()).is_true()
	runner.request(preload("res://src/combat/actions/roll.tres"))
	assert_bool(_stamina.is_sprinting()).is_false()
	runner.advance(0.65)
	_assert_stamina(78.0)
	runner.advance(0.5)
	assert_bool(_stamina.is_sprinting()).is_true()
	_assert_stamina(72.0)


func test_refill_waits_after_a_sprint() -> void:
	_stamina.sprint_held = true
	_run(1.0)
	_stamina.sprint_held = false
	_run(0.5)
	_assert_stamina(88.0)
	_run(0.2)
	_assert_stamina(92.0)


func test_spending_restarts_the_wait() -> void:
	_stamina.spend(50.0)
	_run(0.5)
	_stamina.spend(10.0)
	_run(0.5)
	_assert_stamina(40.0)


func test_maximum_follows_the_stat_sheet() -> void:
	_sheet.add(&"armour", [StatModifier.flat(MAX_STAMINA, 20.0)])
	_assert_stamina(100.0)
	_run(1.0)
	_assert_stamina(120.0)
	_sheet.remove(&"armour")
	_assert_stamina(100.0)


func test_regeneration_follows_the_stat_sheet() -> void:
	_sheet.add(&"food", [StatModifier.percent(StatModifier.Stat.STAMINA_REGEN, 0.5)])
	_stamina.spend(100.0)
	_run(1.6)
	_assert_stamina(60.0)


func test_changes_are_reported() -> void:
	var seen: Array[float] = []
	_stamina.changed.connect(func() -> void: seen.append(_stamina.current))
	_stamina.spend(18.0)
	assert_array(seen).is_equal([82.0])
	_run(1.0)
	assert_float(seen.back()).is_equal_approx(98.0, 0.01)


func test_sprint_may_run_out_within_one_step() -> void:
	_stamina.spend(76.0)
	_stamina.sprint_held = true
	_stamina.advance(4.0)
	# 2 s of sprint, 0.6 s pause, then 1.4 s of refilling.
	_assert_stamina(56.0)


func test_no_sprint_while_staggered() -> void:
	var runner: ActionRunner = ActionRunner.new(_stamina)
	_stamina.sprint_held = true
	runner.stagger(0.5)
	assert_bool(_stamina.is_sprinting()).is_false()
	runner.advance(0.5)
	_assert_stamina(100.0)
	assert_bool(_stamina.is_sprinting()).is_true()

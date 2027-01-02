extends GdUnitTestSuite
## Criteria 6-9 and 22-25 of docs/specs/005-combat.md.

const LIGHT: CombatAction = preload("res://src/combat/actions/light_attack.tres")
const ROLL: CombatAction = preload("res://src/combat/actions/roll.tres")
const PARRY: CombatAction = preload("res://src/combat/actions/parry.tres")
const FRONT: Vector3 = Vector3.FORWARD
const BACK: Vector3 = Vector3.BACK
## The second strike of the double attack lands this long after the first.
const DOUBLE_STRIKE_GAP: float = 0.52

var _health: Health
var _stamina: Stamina
var _runner: ActionRunner
var _defender: Defender


func before_test() -> void:
	var sheet: StatSheet = StatSheet.new({
		StatModifier.Stat.MAX_HEALTH: 120.0,
		StatModifier.Stat.MAX_STAMINA: 100.0,
		StatModifier.Stat.STAMINA_REGEN: 40.0,
	})
	_health = Health.new(sheet)
	_stamina = Stamina.new(sheet)
	_runner = ActionRunner.new(_stamina)
	_defender = Defender.new(_health, _stamina, _runner)
	_defender.facing = FRONT


func _run(seconds: float, fps: int = 100) -> void:
	for i: int in roundi(seconds * fps):
		_defender.advance(1.0 / fps)


func _set_stamina(amount: float) -> void:
	_stamina.spend(100.0 - amount)


func _from(degrees: float) -> Vector3:
	return FRONT.rotated(Vector3.UP, deg_to_rad(degrees))


func _assert_state(health: int, stamina: float) -> void:
	assert_int(_health.current).is_equal(health)
	assert_float(_stamina.current).is_equal_approx(stamina, 0.01)


func test_roll_protects_only_in_its_first_part(
		at: float, health: int,
		test_parameters: Array = [[0.02, 102], [0.06, 120], [0.20, 120], [0.39, 120], [0.41, 102], [0.50, 102]]) -> void:
	_runner.request(ROLL)
	_run(at)
	_defender.receive(18.0, FRONT)
	assert_int(_health.current).is_equal(health)


func test_shield_turns_damage_into_stamina() -> void:
	_stamina.shield_held = true
	assert_int(_defender.receive(18.0, FRONT)).is_equal(Defender.Result.BLOCKED)
	_assert_state(120, 82.0)


func test_shield_does_not_cover_the_back() -> void:
	_stamina.shield_held = true
	assert_int(_defender.receive(18.0, BACK)).is_equal(Defender.Result.HURT)
	_assert_state(102, 100.0)


func test_running_out_while_blocking_breaks_the_guard() -> void:
	_set_stamina(30.0)
	_stamina.shield_held = true
	assert_int(_defender.receive(35.0, FRONT)).is_equal(Defender.Result.GUARD_BROKEN)
	_assert_state(120, 0.0)
	_run(0.75)
	assert_float(_stamina.current).is_greater(0.0)
	assert_bool(_runner.request(LIGHT)).is_false()
	_run(0.24)
	assert_bool(_runner.is_busy()).is_false()
	_run(0.02)
	assert_bool(_runner.request(LIGHT)).is_true()


func test_parry_works_only_in_its_window(
		at: float, result: Defender.Result, test_parameters: Array = [
			[0.05, Defender.Result.HURT], [0.15, Defender.Result.PARRIED], [0.40, Defender.Result.HURT]]) -> void:
	_runner.request(PARRY)
	_run(at)
	assert_int(_defender.receive(18.0, FRONT)).is_equal(result)
	assert_int(_health.current).is_equal(120 if result == Defender.Result.PARRIED else 102)


func test_a_parry_costs_no_stamina_for_the_hit() -> void:
	_runner.request(PARRY)
	_run(0.15)
	_defender.receive(35.0, FRONT)
	_assert_state(120, 90.0)
	assert_object(_runner.current).is_same(PARRY)


func test_the_double_strike_punishes_a_broken_guard() -> void:
	_set_stamina(10.0)
	_stamina.shield_held = true
	assert_int(_defender.receive(14.0, FRONT)).is_equal(Defender.Result.GUARD_BROKEN)
	assert_int(_health.current).is_equal(120)
	_run(DOUBLE_STRIKE_GAP)
	assert_int(_defender.receive(14.0, FRONT)).is_equal(Defender.Result.HURT)
	assert_int(_health.current).is_equal(106)


func test_a_shield_cannot_be_raised_without_stamina() -> void:
	_set_stamina(0.0)
	_stamina.shield_held = true
	_defender.receive(18.0, FRONT)
	assert_int(_health.current).is_equal(102)


func test_a_block_that_takes_the_last_stamina_breaks_the_guard() -> void:
	_set_stamina(18.0)
	_stamina.shield_held = true
	assert_int(_defender.receive(18.0, FRONT)).is_equal(Defender.Result.GUARD_BROKEN)
	_assert_state(120, 0.0)
	assert_bool(_runner.request(LIGHT)).is_false()


func test_the_front_reaches_sixty_degrees_to_both_sides(
		degrees: float, covered: bool, test_parameters: Array = [
			[59.0, true], [-59.0, true], [61.0, false], [-61.0, false]]) -> void:
	_stamina.shield_held = true
	_defender.receive(18.0, _from(degrees))
	assert_int(_health.current).is_equal(120 if covered else 102)


func test_a_parry_covers_the_same_angle(
		degrees: float, covered: bool, test_parameters: Array = [
			[59.0, true], [-59.0, true], [61.0, false], [-61.0, false]]) -> void:
	_runner.request(PARRY)
	_run(0.15)
	_defender.receive(18.0, _from(degrees))
	assert_int(_health.current).is_equal(120 if covered else 102)


func test_height_does_not_change_the_angle() -> void:
	_stamina.shield_held = true
	_defender.receive(18.0, _from(50.0) + Vector3.UP * 3.0)
	assert_int(_health.current).is_equal(120)


func test_a_hit_protects_from_the_second_strike() -> void:
	_runner.request(LIGHT)
	_run(0.1)
	_defender.receive(14.0, FRONT)
	assert_bool(_runner.is_busy()).is_false()
	_run(DOUBLE_STRIKE_GAP)
	assert_int(_defender.receive(14.0, FRONT)).is_equal(Defender.Result.EVADED)
	assert_int(_health.current).is_equal(106)


func test_a_hit_staggers_and_protects_for_a_moment() -> void:
	_defender.receive(14.0, FRONT)
	_run(0.15)
	assert_bool(_runner.request(LIGHT)).is_false()
	_run(0.24)
	assert_bool(_runner.is_busy()).is_false()
	_run(0.02)
	assert_bool(_runner.request(LIGHT)).is_true()
	_run(0.28)
	_defender.receive(14.0, FRONT)
	assert_int(_health.current).is_equal(106)
	_run(0.02)
	_defender.receive(14.0, FRONT)
	assert_int(_health.current).is_equal(92)


func test_a_hit_during_a_broken_guard_does_not_shorten_it() -> void:
	_set_stamina(10.0)
	_stamina.shield_held = true
	_defender.receive(14.0, FRONT)
	_run(0.3)
	_defender.receive(14.0, FRONT)
	_run(0.69)
	assert_bool(_runner.is_staggered()).is_true()
	_run(0.02)
	assert_bool(_runner.is_staggered()).is_false()


func test_a_late_hit_during_a_broken_guard_makes_it_longer() -> void:
	_set_stamina(10.0)
	_stamina.shield_held = true
	_defender.receive(14.0, FRONT)
	_run(0.9)
	_defender.receive(14.0, FRONT)
	_run(0.39)
	assert_bool(_runner.is_staggered()).is_true()
	_run(0.02)
	assert_bool(_runner.is_staggered()).is_false()


func test_the_shield_is_down_during_actions_and_staggering() -> void:
	_stamina.shield_held = true
	assert_bool(_stamina.is_shield_up()).is_true()
	_runner.request(LIGHT)
	assert_bool(_stamina.is_shield_up()).is_false()
	_run(0.75)
	assert_bool(_stamina.is_shield_up()).is_true()
	_defender.receive(14.0, BACK)
	assert_bool(_stamina.is_shield_up()).is_false()
	_run(0.4)
	assert_bool(_stamina.is_shield_up()).is_true()


func test_pausing_also_stops_the_protection() -> void:
	_defender.receive(14.0, FRONT)
	_runner.paused = true
	_run(2.0)
	_runner.paused = false
	assert_bool(_runner.is_staggered()).is_true()
	assert_int(_defender.receive(14.0, FRONT)).is_equal(Defender.Result.EVADED)


func test_defence_reduces_the_damage() -> void:
	var sheet: StatSheet = StatSheet.new({
		StatModifier.Stat.MAX_HEALTH: 120.0,
		StatModifier.Stat.MAX_STAMINA: 100.0,
		StatModifier.Stat.DEFENCE: 100.0,
	})
	var health: Health = Health.new(sheet)
	var stamina: Stamina = Stamina.new(sheet)
	Defender.new(health, stamina, ActionRunner.new(stamina)).receive(18.0, FRONT)
	assert_int(health.current).is_equal(111)


func test_a_parry_right_after_being_hurt_still_counts() -> void:
	_defender.receive(14.0, FRONT)
	_run(0.3)
	# Remembered, so it starts at the end of the stagger.
	_runner.request(PARRY)
	_run(DOUBLE_STRIKE_GAP - 0.3)
	assert_int(_defender.receive(14.0, BACK)).is_equal(Defender.Result.EVADED)
	assert_int(_defender.receive(14.0, FRONT)).is_equal(Defender.Result.PARRIED)
	assert_int(_health.current).is_equal(106)


func test_protection_lasts_until_after_the_whole_stagger() -> void:
	_set_stamina(10.0)
	_stamina.shield_held = true
	_defender.receive(14.0, FRONT)
	_run(0.1)
	_defender.receive(14.0, FRONT)
	assert_int(_health.current).is_equal(106)
	_run(1.19)
	assert_int(_defender.receive(14.0, BACK)).is_equal(Defender.Result.EVADED)
	_run(0.02)
	assert_int(_defender.receive(14.0, BACK)).is_equal(Defender.Result.HURT)


func test_exactly_sixty_degrees_is_still_the_front(
		side: float, test_parameters: Array = [[60.0], [-60.0]]) -> void:
	_stamina.shield_held = true
	for look: int in range(0, 360, 15):
		_defender.facing = _from(look)
		_stamina.advance(5.0)
		assert_int(_defender.receive(1.0, _from(look + side))).is_equal(Defender.Result.BLOCKED)


func test_stamina_refills_at_full_speed_while_the_guard_is_broken() -> void:
	_set_stamina(10.0)
	_stamina.shield_held = true
	_defender.receive(14.0, FRONT)
	_run(1.0)
	_assert_state(120, 16.0)


func test_the_shield_is_up_right_after_an_interruption() -> void:
	_stamina.shield_held = true
	_runner.request(LIGHT)
	_runner.interrupt()
	assert_bool(_stamina.is_shield_up()).is_true()


func test_being_hurt_forgets_the_remembered_press() -> void:
	_runner.request(LIGHT)
	_run(0.6)
	_runner.request(LIGHT)
	_defender.receive(14.0, FRONT)
	_run(0.45)
	assert_bool(_runner.is_busy()).is_false()


func test_just_above_sixty_degrees_is_not_the_front(
		side: float, test_parameters: Array = [[60.1], [-60.1]]) -> void:
	_stamina.shield_held = true
	assert_int(_defender.receive(1.0, _from(side))).is_equal(Defender.Result.HURT)

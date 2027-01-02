extends GdUnitTestSuite
## Criteria 3, 5, 9, 10, 26, 27, 36, 44, 45 and 46 of docs/specs/005-combat.md, with the real skeleton.

const MOVES: WeaponMoves = preload("res://src/combat/sword_and_shield.tres")
const SKELETON: EnemyRules = preload("res://src/enemies/skeleton_swordsman/skeleton_swordsman.tres")
const ROLL: CombatAction = preload("res://src/combat/actions/roll.tres")
const PARRY: CombatAction = preload("res://src/combat/actions/parry.tres")
const FRONT: Vector3 = Vector3.FORWARD
const QUICK: int = 0
const DOUBLE: int = 1
const LIGHT_TIME: float = 0.75
const RIPOSTE_TIME: float = 1.2

var _stamina: Stamina
var _health: Health
var _runner: ActionRunner
var _defender: Defender
var _attacks: PlayerAttacks
var _enemy: EnemyBrain
## The health the enemy lost to each hit.
var _losses: Array[int] = []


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
	_attacks = PlayerAttacks.new(MOVES, _defender, _runner)
	_losses = []
	_meet(_new_enemy(1000), 2.0)


## Without an attack it only stands there.
func _new_enemy(health: int, attack: int = -1) -> EnemyBrain:
	var rules: EnemyRules = SKELETON.duplicate()
	rules.max_health = health
	if attack < 0:
		rules.min_wait = 1000.0
		rules.max_wait = 1000.0
	else:
		rules.attacks = [SKELETON.attacks[attack]]
	var enemy: EnemyBrain = EnemyBrain.new(rules)
	enemy.facing = -FRONT
	if attack < 0:
		# Takes the long wait.
		enemy.make_defenceless()
		enemy.begin_riposte()
		enemy.end_riposte()
	return enemy


func _meet(enemy: EnemyBrain, distance: float) -> void:
	_enemy = enemy
	_attacks.targets = {enemy: FRONT * distance}


func _step(delta: float) -> void:
	var before: int = _enemy.health.current
	_defender.advance(delta)
	for enemy: EnemyBrain in _attacks.targets:
		enemy.advance(delta, -_attacks.targets[enemy])
	_attacks.settle()
	if _enemy.health.current < before:
		_losses.append(before - _enemy.health.current)


func _run(seconds: float, fps: int = 100) -> void:
	for i: int in roundi(seconds * fps):
		_step(1.0 / fps)


func test_three_light_attacks_form_a_combo() -> void:
	for i: int in 4:
		_stamina.spend(-100.0)
		_attacks.light()
		_run(1.03 if i == 2 else 0.76)
	assert_array(_losses).is_equal([20, 20, 26, 20])


func test_the_combo_works_with_buttons_pressed_early() -> void:
	_attacks.light()
	_run(0.6)
	_attacks.light()
	_run(0.75)
	_attacks.light()
	_run(1.5)
	assert_array(_losses).is_equal([20, 20, 26])


func test_the_skeleton_dies_from_four_light_or_two_heavy_attacks(
		heavy: bool, count: int, test_parameters: Array = [[false, 4], [true, 2]]) -> void:
	_meet(_new_enemy(80), 2.0)
	for i: int in count:
		assert_bool(_enemy.is_dead()).is_false()
		_stamina.spend(-100.0)
		if heavy:
			_attacks.heavy()
		else:
			_attacks.light()
		_run(1.41 if heavy else 1.03 if i == 2 else 0.76)
	assert_bool(_enemy.is_dead()).is_true()


func test_a_heavy_attack_ends_the_combo() -> void:
	_attacks.light()
	_run(0.76)
	_attacks.heavy()
	_run(1.41)
	_attacks.light()
	_run(0.76)
	assert_array(_losses).is_equal([20, 40, 20])


func test_the_combo_goes_on_only_for_a_short_time(
		pause: float, third: int, test_parameters: Array = [[0.28, 26], [0.32, 20], [0.4, 20]]) -> void:
	for i: int in 2:
		_attacks.light()
		_run(LIGHT_TIME)
	_run(pause)
	_stamina.spend(-100.0)
	_attacks.light()
	_run(1.03)
	assert_array(_losses).is_equal([20, 20, third])


func test_rolling_parrying_and_being_hurt_end_the_combo(
		what: int, test_parameters: Array = [[0], [1], [2]]) -> void:
	for i: int in 2:
		_attacks.light()
		_run(LIGHT_TIME)
	_stamina.spend(-100.0)
	match what:
		0:
			_runner.request(ROLL)
			_run(0.65)
		1:
			_runner.request(PARRY)
			_run(0.7)
		2:
			_defender.receive(1.0, FRONT)
			_run(0.4)
	_attacks.light()
	_run(1.03)
	assert_array(_losses).is_equal([20, 20, 20])


func test_a_strike_hurts_exactly_once_at_any_frame_rate(
		fps: int, test_parameters: Array = [[30], [60], [144]]) -> void:
	_attacks.light()
	_run(1.0, fps)
	_attacks.heavy()
	_run(1.5, fps)
	assert_array(_losses).is_equal([20, 40])


func test_a_light_or_heavy_attack_becomes_a_riposte(
		heavy: bool, distance: float, after: float, loss: int,
		test_parameters: Array = [
			[false, 2.0, 1.0, 60], [false, 2.0, 1.9, 60], [false, 2.0, 2.1, 20],
			[false, 2.4, 1.0, 60], [true, 2.0, 1.0, 60], [true, 2.0, 2.1, 40],
			[true, 2.45, 1.0, 60],
		]) -> void:
	_meet(_new_enemy(1000), distance)
	_enemy.make_defenceless()
	_run(after)
	if heavy:
		_attacks.heavy()
	else:
		_attacks.light()
	_run(1.3)
	assert_array(_losses).is_equal([loss])


func test_too_far_away_it_stays_an_ordinary_attack(
		heavy: bool, test_parameters: Array = [[false], [true]]) -> void:
	_meet(_new_enemy(1000), 2.6)
	_enemy.make_defenceless()
	if heavy:
		_attacks.heavy()
	else:
		_attacks.light()
	assert_object(_runner.current).is_same(MOVES.heavy if heavy else MOVES.lights[0])
	assert_bool(_enemy.can_be_riposted()).is_true()


func test_a_riposte_needs_to_look_at_the_enemy(
		degrees: float, expected: bool, test_parameters: Array = [[59.0, true], [-59.0, true], [61.0, false]]) -> void:
	_enemy.make_defenceless()
	_defender.facing = FRONT.rotated(Vector3.UP, deg_to_rad(degrees))
	_attacks.light()
	assert_bool(_runner.current == MOVES.riposte).is_equal(expected)
	_run(1.0)
	assert_array(_losses).is_equal([60] if expected else [])


func test_an_early_button_is_judged_when_the_attack_starts() -> void:
	_runner.request(PARRY)
	_run(0.1)
	_enemy.make_defenceless()
	_run(0.45)
	_attacks.light()
	assert_object(_runner.current).is_same(PARRY)
	_attacks.targets[_enemy] = FRONT * 2.6
	_run(0.2)
	assert_object(_runner.current).is_same(MOVES.lights[0])


func test_one_riposte_after_a_parry() -> void:
	_enemy.make_defenceless()
	_attacks.light()
	_run(1.1)
	_attacks.light()
	_run(1.0)
	assert_array(_losses).is_equal([60, 20])


func test_a_riposte_starts_without_stamina() -> void:
	_enemy.make_defenceless()
	_stamina.spend(100.0)
	assert_bool(_attacks.light()).is_true()
	assert_object(_runner.current).is_same(MOVES.riposte)


func test_the_enemy_stays_defenceless_until_the_riposte_ends() -> void:
	_enemy.make_defenceless()
	_run(1.9)
	_attacks.light()
	_run(RIPOSTE_TIME - 0.02)
	assert_bool(_enemy.is_defenceless()).is_true()
	_run(0.03)
	assert_bool(_enemy.is_defenceless()).is_false()


func test_the_enemy_recovers_after_the_riposte_even_with_time_left() -> void:
	_enemy.make_defenceless()
	_attacks.light()
	_run(RIPOSTE_TIME + 0.01)
	assert_bool(_enemy.is_defenceless()).is_false()
	assert_bool(_enemy.runner.is_staggered()).is_false()


func test_a_riposte_can_end_with_a_roll() -> void:
	_enemy.make_defenceless()
	_attacks.light()
	_run(0.66)
	assert_bool(_runner.request(ROLL)).is_false()
	assert_bool(_enemy.is_defenceless()).is_true()
	_run(0.21)
	assert_object(_runner.current).is_same(ROLL)
	assert_bool(_enemy.is_defenceless()).is_false()
	assert_array(_losses).is_equal([60])


func test_the_player_cannot_be_hurt_during_a_riposte() -> void:
	_enemy.make_defenceless()
	_attacks.light()
	for i: int in 119:
		assert_int(_defender.receive(35.0, -FRONT)).is_equal(Defender.Result.EVADED)
		_step(0.01)
	assert_int(_health.current).is_equal(120)


func test_a_riposte_only_hurts_its_enemy() -> void:
	var other: EnemyBrain = _new_enemy(1000)
	_attacks.targets[other] = FRONT * 1.0
	_enemy.make_defenceless()
	_attacks.light()
	_run(1.3)
	assert_array(_losses).is_equal([60])
	assert_int(other.health.current).is_equal(1000)


func test_the_closest_defenceless_enemy_gets_the_riposte() -> void:
	var closer: EnemyBrain = _new_enemy(1000)
	_attacks.targets[closer] = FRONT * 1.5
	_enemy.make_defenceless()
	closer.make_defenceless()
	_attacks.light()
	_run(1.3)
	assert_int(closer.health.current).is_equal(940)
	assert_array(_losses).is_equal([])


func test_a_parried_enemy_becomes_defenceless() -> void:
	_meet(_new_enemy(1000, QUICK), 2.0)
	_run(0.35)
	_runner.request(PARRY)
	_run(0.2)
	assert_bool(_enemy.is_defenceless()).is_true()
	assert_int(_health.current).is_equal(120)


func test_an_evaded_strike_does_not_hit_later() -> void:
	_meet(_new_enemy(1000, QUICK), 2.0)
	_run(0.14)
	_runner.request(ROLL)
	# The blade moves from 0.50 to 0.62, the roll protects until 0.54.
	_run(0.50)
	assert_int(_health.current).is_equal(120)


func test_the_skeleton_hurts_once_with_each_strike(
		attack: int, damage: int, test_parameters: Array = [[0, 18], [1, 14], [2, 35]]) -> void:
	_meet(_new_enemy(1000, attack), 2.0)
	_run(1.4)
	assert_int(_health.current).is_equal(120 - damage)


func test_the_skeletons_strikes_have_reach_and_arc(
		attack: int, distance: float, degrees: float, hurt: bool,
		test_parameters: Array = [
			[0, 2.4, 0.0, true], [0, 2.5, 0.0, false], [0, 1.0, 49.0, true], [0, 1.0, 51.0, false],
			[1, 2.4, 0.0, true], [1, 2.5, 0.0, false], [1, 1.0, 49.0, true], [1, 1.0, 51.0, false],
			[2, 2.4, 0.0, true], [2, 2.5, 0.0, false], [2, 1.0, 29.0, true], [2, 1.0, 31.0, false],
		]) -> void:
	_meet(_new_enemy(1000, attack), 2.0)
	_enemy.advance(0.001, -FRONT * 2.0)
	_enemy.runner.advance(_enemy.attack.strikes[0].windup)
	_attacks.targets[_enemy] = FRONT * distance
	_enemy.facing = (-FRONT).rotated(Vector3.UP, deg_to_rad(degrees))
	_attacks.settle()
	assert_bool(_health.current < 120).is_equal(hurt)


func test_both_can_die_in_the_same_step() -> void:
	_meet(_new_enemy(20, QUICK), 2.0)
	_health.hit(119.0)
	_run(0.2)
	_attacks.light()
	_run(0.35)
	assert_bool(_enemy.is_dead()).is_true()
	assert_int(_health.current).is_equal(0)


func test_a_dead_enemy_neither_hits_nor_gets_hit() -> void:
	_meet(_new_enemy(10, QUICK), 2.0)
	_run(0.2)
	_enemy.receive(10.0)
	_attacks.light()
	_run(1.0)
	assert_int(_health.current).is_equal(120)
	assert_bool(_enemy.runner.is_staggered()).is_false()


func test_a_riposte_that_kills_leaves_no_stagger() -> void:
	_meet(_new_enemy(60), 2.0)
	_enemy.make_defenceless()
	_attacks.light()
	_run(1.3)
	assert_bool(_enemy.is_dead()).is_true()
	assert_bool(_enemy.is_defenceless()).is_false()
	assert_bool(_enemy.runner.is_staggered()).is_false()


## Advances the enemy even while it is not among the targets.
func _run_enemy(seconds: float) -> void:
	for i: int in roundi(seconds * 100):
		_defender.advance(0.01)
		_enemy.advance(0.01, -FRONT * 2.0)
		_attacks.settle()


func test_both_can_die_even_if_the_dead_enemy_is_removed_at_once() -> void:
	_meet(_new_enemy(20, QUICK), 2.0)
	_enemy.health.changed.connect(func() -> void:
		if _enemy.is_dead():
			_attacks.targets.erase(_enemy))
	_health.hit(119.0)
	_run(0.2)
	_attacks.light()
	_run(0.35)
	assert_bool(_enemy.is_dead()).is_true()
	assert_dict(_attacks.targets).is_empty()
	assert_int(_health.current).is_equal(0)


func test_an_ended_strike_does_not_hit_when_the_enemy_becomes_a_target_again(
		removed_after: float, test_parameters: Array = [[0.0], [0.56]]) -> void:
	_meet(_new_enemy(1000, QUICK), 5.0)
	_run_enemy(removed_after)
	_attacks.targets.clear()
	# The blade moves from 0.50 to 0.62.
	_run_enemy(0.9 - removed_after)
	assert_int(_enemy.runner.phase()).is_equal(ActionRunner.Phase.RECOVERY)
	_attacks.targets[_enemy] = FRONT * 2.0
	_run_enemy(0.3)
	assert_int(_health.current).is_equal(120)


func test_an_ended_strike_does_not_hit_who_comes_closer() -> void:
	_meet(_new_enemy(1000, QUICK), 2.0)
	_run(0.2)
	_attacks.targets[_enemy] = FRONT * 5.0
	_run(0.5)
	assert_int(_enemy.runner.phase()).is_equal(ActionRunner.Phase.RECOVERY)
	_attacks.targets[_enemy] = FRONT * 2.0
	_run(0.3)
	assert_int(_health.current).is_equal(120)


func test_the_skeletons_strike_hurts_exactly_once_at_any_frame_rate(
		fps: int, test_parameters: Array = [[5], [10], [30], [60], [144]]) -> void:
	_meet(_new_enemy(1000, QUICK), 2.0)
	# Shifts the steps, so at 5 FPS the whole active part is within one step.
	_step(0.05)
	_run(1.2, fps)
	assert_int(_health.current).is_equal(102)


func test_the_skeletons_strikes_match_the_specification() -> void:
	var rows: Array[Array] = []
	for attack: EnemyAttack in SKELETON.attacks:
		for strike: CombatAction in attack.strikes:
			rows.append([strike.id, strike.damage, strike.reach, strike.arc])
	assert_array(rows).is_equal([
		[&"quick_slash", 18.0, 2.4, 100.0],
		[&"double_first", 14.0, 2.4, 100.0],
		[&"double_second", 14.0, 2.4, 100.0],
		[&"delayed_heavy", 35.0, 2.4, 60.0],
	])


func test_the_second_strike_of_the_double_has_its_own_damage_reach_and_arc(
		distance: float, degrees: float, loss: int,
		test_parameters: Array = [
			[2.4, 0.0, 14], [2.5, 0.0, 0], [1.0, 49.0, 14], [1.0, -49.0, 14], [1.0, 51.0, 0], [1.0, -51.0, 0],
		]) -> void:
	_meet(_new_enemy(1000, DOUBLE), 2.0)
	_run(0.2)
	# Out of reach of the first strike, which ends at 0.57.
	_attacks.targets[_enemy] = FRONT * 5.0
	_run(0.5)
	assert_int(_health.current).is_equal(120)
	assert_object(_enemy.runner.current).is_same(SKELETON.attacks[DOUBLE].strikes[1])
	_enemy.runner.advance(_enemy.runner.phase_time_left())
	_attacks.targets[_enemy] = FRONT * distance
	_enemy.facing = (-FRONT).rotated(Vector3.UP, deg_to_rad(degrees))
	_attacks.settle()
	assert_int(_health.current).is_equal(120 - loss)


func test_the_combo_works_after_standing_still() -> void:
	_run(5.0)
	for i: int in 3:
		assert_bool(_attacks.light()).is_true()
		_run(1.03 if i == 2 else LIGHT_TIME + 0.1)
	assert_array(_losses).is_equal([20, 20, 26])


func test_every_hit_is_reported_once_with_its_strike() -> void:
	var hits: Array = []
	_attacks.struck.connect(func(enemy: EnemyBrain, strike: CombatAction) -> void:
		hits.append([enemy, strike, enemy.health.current]))
	_attacks.light()
	_run(1.5)
	# The enemy has already taken it.
	assert_array(hits).is_equal([[_enemy, MOVES.lights[0], 980]])
	_meet(_enemy, 10.0)
	_attacks.light()
	_run(1.5)
	assert_int(hits.size()).is_equal(1)


func test_every_outcome_of_an_enemy_strike_is_reported(action: CombatAction, shield: bool, stamina: float, result: Defender.Result,
		test_parameters: Array = [
			[null, false, 100.0, Defender.Result.HURT],
			[null, true, 100.0, Defender.Result.BLOCKED],
			[null, true, 5.0, Defender.Result.GUARD_BROKEN],
			[PARRY, false, 100.0, Defender.Result.PARRIED],
			[ROLL, false, 100.0, Defender.Result.EVADED],
		]) -> void:
	var results: Array = []
	_attacks.was_struck.connect(func(enemy: EnemyBrain, got: Defender.Result) -> void: results.append([enemy, got]))
	_meet(_new_enemy(1000, QUICK), 1.5)
	_stamina.spend(100.0 - stamina)
	_stamina.shield_held = shield
	for i: int in 500:
		var close: bool = _enemy.runner.phase() == ActionRunner.Phase.WINDUP and _enemy.runner.phase_time_left() < 0.09
		if close and action != null and not _runner.is_busy():
			_runner.request(action)
		_step(0.01)
		if not results.is_empty():
			break
	assert_array(results).is_equal([[_enemy, result]])

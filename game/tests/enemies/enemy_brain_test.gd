extends GdUnitTestSuite
## Criteria 9 (the enemy's part), 13, 14, 35 and 43 of docs/specs/005-combat.md.

const RULES: EnemyRules = preload("res://src/enemies/skeleton_swordsman/skeleton_swordsman.tres")
const FRONT: Vector3 = Vector3.FORWARD

var _rules: EnemyRules
var _brain: EnemyBrain


func before_test() -> void:
	_rules = RULES.duplicate()
	# Enough health to survive every test.
	_rules.max_health = 1000
	_new_brain()


func _new_brain() -> void:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 7
	_brain = EnemyBrain.new(_rules, random)


func _only_attack(index: int) -> void:
	_rules.attacks = [RULES.attacks[index]]
	_new_brain()


func _run(seconds: float, offset: Vector3, fps: int = 100) -> void:
	for i: int in roundi(seconds * fps):
		_brain.advance(1.0 / fps, offset)


func _turned() -> float:
	return rad_to_deg(FRONT.angle_to(_brain.facing))


func test_numbers_match_the_specification() -> void:
	assert_int(RULES.max_health).is_equal(80)
	assert_float(RULES.speed).is_equal(2.5)
	assert_float(RULES.attack_range).is_equal(2.2)
	var times: Array[Array] = []
	for attack: EnemyAttack in RULES.attacks:
		var row: Array = [attack.id, attack.weight]
		for strike: CombatAction in attack.strikes:
			row.append_array([strike.windup, strike.active, strike.recovery])
		times.append(row)
	assert_array(times).is_equal([
		[&"quick", 45.0, 0.5, 0.12, 0.7],
		[&"double", 30.0, 0.45, 0.12, 0.0, 0.4, 0.12, 0.9],
		[&"heavy", 25.0, 1.1, 0.15, 1.2],
	])


func test_walks_towards_a_player_at_eleven_metres() -> void:
	_brain.advance(0.01, FRONT * 11.0)
	assert_vector(_brain.velocity).is_equal_approx(FRONT * 2.5, Vector3.ONE * 0.001)


func test_ignores_a_player_at_thirteen_metres_until_hit() -> void:
	_run(1.0, FRONT * 13.0)
	assert_vector(_brain.velocity).is_equal(Vector3.ZERO)
	assert_bool(_brain.has_noticed()).is_false()
	_brain.receive(1.0)
	_brain.advance(0.01, FRONT * 13.0)
	assert_vector(_brain.velocity).is_equal_approx(FRONT * 2.5, Vector3.ONE * 0.001)


func test_keeps_following_once_noticed() -> void:
	_brain.advance(0.01, FRONT * 11.0)
	_brain.advance(0.01, FRONT * 15.0)
	assert_vector(_brain.velocity).is_not_equal(Vector3.ZERO)


func test_attacks_only_from_within_its_range() -> void:
	_run(1.0, FRONT * 2.3)
	assert_object(_brain.attack).is_null()
	_brain.advance(0.01, FRONT * 2.1)
	assert_object(_brain.attack).is_not_null()
	assert_vector(_brain.velocity).is_equal(Vector3.ZERO)


func test_turns_to_the_player_before_walking() -> void:
	_run(0.5, Vector3.BACK * 8.0)
	assert_float(_turned()).is_equal_approx(90.0, 0.5)
	assert_vector(_brain.velocity).is_equal(Vector3.ZERO)
	_run(0.5, Vector3.BACK * 8.0)
	assert_vector(_brain.velocity).is_equal_approx(Vector3.BACK * 2.5, Vector3.ONE * 0.001)


func test_turns_during_the_windup_only(
		side: Vector3, fps: int, test_parameters: Array = [
			[Vector3.RIGHT, 30], [Vector3.RIGHT, 144], [Vector3.LEFT, 60]]) -> void:
	_only_attack(0)
	_brain.advance(0.0001, side * 2.0)
	assert_int(_brain.runner.phase()).is_equal(ActionRunner.Phase.WINDUP)
	_run(0.55, side * 2.0, fps)
	assert_int(_brain.runner.phase()).is_equal(ActionRunner.Phase.ACTIVE)
	assert_float(_turned()).is_equal_approx(60.0, 0.5)
	assert_float(_brain.facing.dot(side)).is_greater(0.8)
	_run(0.5, side * 2.0, fps)
	assert_float(_turned()).is_equal_approx(60.0, 0.5)


func test_stands_and_turns_slowly_while_waiting() -> void:
	_rules.min_wait = 1.0
	_rules.max_wait = 1.0
	_only_attack(0)
	_run(1.33, FRONT * 2.0)
	assert_object(_brain.attack).is_null()
	_run(0.5, Vector3.RIGHT * 2.0)
	assert_float(_turned()).is_equal_approx(90.0, 3.0)
	assert_vector(_brain.velocity).is_equal(Vector3.ZERO)
	assert_object(_brain.attack).is_null()


func test_follows_while_waiting_if_the_player_leaves() -> void:
	_only_attack(0)
	_run(1.33, FRONT * 2.0)
	_brain.advance(0.01, FRONT * 4.0)
	assert_object(_brain.attack).is_null()
	assert_vector(_brain.velocity).is_equal_approx(FRONT * 2.5, Vector3.ONE * 0.001)


func test_waits_between_attacks() -> void:
	_only_attack(0)
	var waits: Array[float] = []
	var idle: float = 0.0
	for i: int in 6000:
		_brain.advance(0.01, FRONT * 2.0)
		if _brain.attack == null:
			idle += 0.01
		elif idle > 0.0:
			waits.append(idle)
			idle = 0.0
	assert_int(waits.size()).is_greater(20)
	assert_float(waits.min()).is_between(0.58, 0.8)
	assert_float(waits.max()).is_between(1.2, 1.42)


func test_the_double_attack_strikes_twice() -> void:
	_only_attack(1)
	var started: Array[StringName] = []
	_brain.runner.started.connect(func(strike: CombatAction) -> void: started.append(strike.id))
	_run(0.58, FRONT * 2.0)
	assert_array(started).is_equal([&"double_first", &"double_second"])
	assert_object(_brain.attack).is_not_null()
	_run(1.42, FRONT * 2.0)
	assert_object(_brain.attack).is_null()


func test_the_result_does_not_depend_on_the_frame_rate() -> void:
	var counts: Array[int] = []
	for fps: int in [30, 60, 144]:
		_new_brain()
		var started: Array[int] = [0]
		_brain.runner.started.connect(func(_strike: CombatAction) -> void: started[0] += 1)
		_run(59.7, FRONT * 2.0, fps)
		counts.append(started[0])
	assert_array(counts).is_equal([counts[0], counts[0], counts[0]])


func test_enough_damage_interrupts_the_attack() -> void:
	_only_attack(2)
	_run(0.2, FRONT * 2.0)
	_brain.receive(20.0)
	assert_object(_brain.attack).is_not_null()
	_run(0.3, FRONT * 2.0)
	_brain.receive(20.0)
	assert_object(_brain.attack).is_null()
	assert_bool(_brain.runner.is_busy()).is_false()
	_run(0.79, FRONT * 2.0)
	assert_bool(_brain.runner.is_staggered()).is_true()
	assert_object(_brain.attack).is_null()
	_run(0.02, FRONT * 2.0)
	assert_bool(_brain.runner.is_staggered()).is_false()


func test_damage_right_after_a_stagger_does_not_count() -> void:
	_brain.receive(40.0)
	_run(0.8, FRONT * 5.0)
	for i: int in 2:
		_run(1.45, FRONT * 5.0)
		_brain.receive(20.0)
		assert_bool(_brain.runner.is_staggered()).is_false()
	_run(0.12, FRONT * 5.0)
	# Three seconds are over, but the earlier damage is not added now.
	_brain.receive(20.0)
	assert_bool(_brain.runner.is_staggered()).is_false()
	_brain.receive(20.0)
	assert_bool(_brain.runner.is_staggered()).is_true()


func test_old_damage_is_forgotten() -> void:
	_brain.receive(20.0)
	_run(3.1, FRONT * 5.0)
	_brain.receive(20.0)
	assert_bool(_brain.runner.is_staggered()).is_false()
	_run(2.9, FRONT * 5.0)
	_brain.receive(20.0)
	assert_bool(_brain.runner.is_staggered()).is_true()


func test_a_parry_leaves_it_defenceless_for_two_seconds() -> void:
	_only_attack(0)
	_run(0.55, FRONT * 2.0)
	_brain.make_defenceless()
	assert_object(_brain.attack).is_null()
	_run(1.99, FRONT * 5.0)
	assert_bool(_brain.is_defenceless()).is_true()
	assert_vector(_brain.velocity).is_equal(Vector3.ZERO)
	_run(0.02, FRONT * 5.0)
	assert_bool(_brain.is_defenceless()).is_false()
	assert_vector(_brain.velocity).is_not_equal(Vector3.ZERO)


func test_a_parry_works_during_the_stagger_immunity() -> void:
	_brain.receive(40.0)
	_run(1.0, FRONT * 2.0)
	_brain.make_defenceless()
	assert_bool(_brain.is_defenceless()).is_true()


func test_damage_while_defenceless_does_not_count_for_the_stagger() -> void:
	_brain.make_defenceless()
	_brain.receive(60.0)
	_run(2.01, FRONT * 5.0)
	_brain.receive(20.0)
	assert_bool(_brain.runner.is_staggered()).is_false()
	# The second hit is enough, so the earlier damage started no immunity either.
	_brain.receive(20.0)
	assert_bool(_brain.runner.is_staggered()).is_true()


func test_death_stops_everything() -> void:
	_run(0.2, FRONT * 2.0)
	_brain.receive(1000.0)
	assert_bool(_brain.is_dead()).is_true()
	_run(3.0, FRONT * 2.0)
	assert_object(_brain.attack).is_null()
	_run(1.0, FRONT * 6.0)
	assert_vector(_brain.velocity).is_equal(Vector3.ZERO)


func test_pausing_stops_it() -> void:
	_brain.runner.paused = true
	_run(1.0, FRONT * 2.0)
	assert_object(_brain.attack).is_null()
	_run(1.0, FRONT * 6.0)
	assert_vector(_brain.velocity).is_equal(Vector3.ZERO)


func test_a_stagger_after_the_defenceless_time_is_an_ordinary_one(
		fps: int, test_parameters: Array = [[30], [60], [144]]) -> void:
	_brain.make_defenceless()
	_run(2.0, FRONT * 5.0, fps)
	assert_bool(_brain.runner.is_staggered()).is_false()
	_brain.receive(40.0)
	assert_bool(_brain.runner.is_staggered()).is_true()
	assert_bool(_brain.is_defenceless()).is_false()


func test_death_ends_the_defenceless_time() -> void:
	_brain.make_defenceless()
	_brain.receive(1000.0)
	assert_bool(_brain.is_dead()).is_true()
	assert_bool(_brain.is_defenceless()).is_false()


func test_a_dead_enemy_cannot_become_defenceless() -> void:
	_brain.receive(1000.0)
	_brain.make_defenceless()
	assert_bool(_brain.is_defenceless()).is_false()
	assert_bool(_brain.runner.is_staggered()).is_false()


## The quick attack ends at 1.32 seconds, then it waits for one second.
func test_waits_again_after_every_stagger(
		before: float, parried: bool, test_parameters: Array = [
			[0.0, false], [0.2, false], [1.83, false], [0.55, true], [1.83, true]]) -> void:
	_rules.min_wait = 1.0
	_rules.max_wait = 1.0
	_only_attack(0)
	_run(before, FRONT * 2.0)
	if parried:
		_brain.make_defenceless()
	else:
		_brain.receive(40.0)
	_run(_rules.defenceless_time if parried else _rules.poise_stagger, FRONT * 2.0)
	assert_bool(_brain.runner.is_staggered()).is_false()
	_run(0.98, FRONT * 2.0)
	assert_object(_brain.attack).is_null()
	_run(0.04, FRONT * 2.0)
	assert_object(_brain.attack).is_not_null()


func test_strikes_start_at_the_same_time_at_any_frame_rate() -> void:
	var expected: Array[float] = _strike_times(144)
	assert_int(expected.size()).is_greater(20)
	for fps: int in [30, 60]:
		var times: Array[float] = _strike_times(fps)
		assert_int(times.size()).is_equal(expected.size())
		for i: int in mini(times.size(), expected.size()):
			assert_float(times[i]).is_equal_approx(expected[i], 1.0 / fps + 0.01)


## The start of the step in which each strike of a minute began.
func _strike_times(fps: int) -> Array[float]:
	_new_brain()
	var times: Array[float] = []
	var now: Array[float] = [0.0]
	_brain.runner.started.connect(func(_strike: CombatAction) -> void: times.append(now[0]))
	for i: int in roundi(59.7 * fps):
		now[0] = float(i) / fps
		_brain.advance(1.0 / fps, FRONT * 2.0)
	return times


func test_turning_stops_within_a_step_when_the_blade_moves() -> void:
	_only_attack(0)
	_brain.advance(0.03, Vector3.RIGHT * 2.0)
	assert_int(_brain.runner.phase()).is_equal(ActionRunner.Phase.WINDUP)
	_run(0.5, Vector3.RIGHT * 2.0, 30)
	assert_int(_brain.runner.phase()).is_equal(ActionRunner.Phase.ACTIVE)
	assert_float(_turned()).is_equal_approx(60.0, 0.5)


func test_notices_from_twelve_metres(
		distance: float, noticed: bool, test_parameters: Array = [
			[11.9, true], [12.1, false]]) -> void:
	_brain.advance(0.01, FRONT * distance)
	assert_bool(_brain.has_noticed()).is_equal(noticed)


func test_the_wait_passes_while_following() -> void:
	_rules.min_wait = 1.0
	_rules.max_wait = 1.0
	_only_attack(0)
	_run(1.33, FRONT * 2.0)
	_run(0.9, FRONT * 4.0)
	_brain.advance(0.01, FRONT * 2.0)
	assert_object(_brain.attack).is_null()
	_run(0.1, FRONT * 4.0)
	_brain.advance(0.01, FRONT * 2.0)
	assert_object(_brain.attack).is_not_null()


func test_height_does_not_matter() -> void:
	_brain.advance(0.01, FRONT * 11.9 + Vector3.UP * 5.0)
	assert_bool(_brain.has_noticed()).is_true()
	assert_vector(_brain.velocity).is_equal_approx(FRONT * 2.5, Vector3.ONE * 0.001)
	_brain.advance(0.01, FRONT * 2.1 + Vector3.UP * 5.0)
	assert_object(_brain.attack).is_not_null()
	assert_float(_brain.facing.y).is_equal_approx(0.0, 0.001)


func test_walks_only_when_nearly_facing_the_player(
		degrees: float, walks: bool, test_parameters: Array = [[59.0, true], [61.0, false]]) -> void:
	_brain.advance(0.0001, FRONT.rotated(Vector3.UP, deg_to_rad(degrees)) * 5.0)
	assert_bool(_brain.velocity.length() > 0.0).is_equal(walks)


func test_a_pause_also_stops_the_stagger_window() -> void:
	_brain.receive(20.0)
	_brain.runner.paused = true
	_run(4.0, FRONT * 5.0)
	_brain.runner.paused = false
	_brain.receive(20.0)
	assert_bool(_brain.runner.is_staggered()).is_true()


func test_a_walk_that_begins_within_a_step_is_not_too_long() -> void:
	_only_attack(0)
	_run(0.01, FRONT * 2.0)
	_brain.runner.advance(_brain.runner.current.duration() - 0.02)
	_brain.advance(0.1, FRONT * 6.0)
	assert_float(_brain.velocity.length() * 0.1).is_equal_approx(2.5 * 0.09, 0.005)


func test_a_listener_can_end_the_step(kill: bool, test_parameters: Array = [[true], [false]]) -> void:
	_only_attack(0)
	_run(0.01, FRONT * 2.0)
	_brain.runner.finished.connect(func(_done: CombatAction) -> void:
		if kill:
			_brain.receive(5000.0)
		else:
			_brain.runner.paused = true)
	_brain.advance(3.0, FRONT * 6.0)
	assert_vector(_brain.velocity).is_equal(Vector3.ZERO)

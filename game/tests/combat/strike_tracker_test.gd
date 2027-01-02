extends GdUnitTestSuite
## Reach, arc and "once per strike" of docs/specs/005-combat.md, with criterion 5.

const MOVES: WeaponMoves = preload("res://src/combat/sword_and_shield.tres")
const ROLL: CombatAction = preload("res://src/combat/actions/roll.tres")
const SKELETON: EnemyRules = preload("res://src/enemies/skeleton_swordsman/skeleton_swordsman.tres")
const FRONT: Vector3 = Vector3.FORWARD

var _runner: ActionRunner
var _strikes: StrikeTracker
var _target: RefCounted


func before_test() -> void:
	_runner = ActionRunner.new()
	_strikes = StrikeTracker.new(_runner)
	_target = RefCounted.new()


## Returns how many times the strike landed.
func _run(seconds: float, offset: Vector3, fps: int = 100) -> int:
	var count: int = 0
	for i: int in roundi(seconds * fps):
		_runner.advance(1.0 / fps)
		count += int(_strikes.lands(_target, FRONT, offset))
		_strikes.end_step()
	return count


func _at(distance: float, degrees: float) -> Vector3:
	return FRONT.rotated(Vector3.UP, deg_to_rad(degrees)) * distance


func test_numbers_match_the_specification() -> void:
	var rows: Array[Array] = []
	for action: CombatAction in MOVES.lights + [MOVES.heavy, MOVES.riposte]:
		rows.append([action.windup, action.active, action.recovery, action.damage, action.stamina_cost])
	assert_array(rows).is_equal([
		[0.3, 0.1, 0.35, 20.0, 18.0],
		[0.3, 0.1, 0.35, 20.0, 18.0],
		[0.4, 0.12, 0.5, 26.0, 18.0],
		[0.65, 0.15, 0.6, 40.0, 30.0],
		[0.4, 0.1, 0.7, 60.0, 0.0],
	])


func test_reach_and_arc(
		heavy: bool, distance: float, degrees: float, hits: int,
		test_parameters: Array = [
			[false, 2.2, 0.0, 1], [false, 2.3, 0.0, 0],
			[false, 1.0, 55.0, 1], [false, 1.0, -55.0, 1], [false, 1.0, 56.0, 0], [false, 1.0, -56.0, 0],
			[true, 2.4, 0.0, 1], [true, 2.5, 0.0, 0],
			[true, 1.0, 45.0, 1], [true, 1.0, -45.0, 1], [true, 1.0, 46.0, 0], [true, 1.0, 180.0, 0],
		]) -> void:
	_runner.request(MOVES.heavy if heavy else MOVES.lights[0])
	assert_int(_run(1.5, _at(distance, degrees))).is_equal(hits)


func test_every_light_attack_reaches_equally_far() -> void:
	for action: CombatAction in MOVES.lights:
		assert_array([action.reach, action.arc]).is_equal([2.2, 110.0])


func test_height_does_not_matter() -> void:
	_runner.request(MOVES.lights[0])
	assert_int(_run(1.0, _at(2.0, 0.0) + Vector3.UP * 3.0)).is_equal(1)


func test_hits_exactly_once_at_any_frame_rate(
		fps: int, test_parameters: Array = [[5], [10], [30], [60], [144]]) -> void:
	_runner.request(MOVES.lights[0])
	assert_int(_run(1.0, _at(2.0, 0.0), fps)).is_equal(1)
	_runner.request(MOVES.lights[0])
	assert_int(_run(1.0, _at(2.0, 0.0), fps)).is_equal(1)


func test_hits_only_in_the_active_part() -> void:
	_runner.request(MOVES.lights[0])
	assert_int(_run(0.29, _at(2.0, 0.0))).is_equal(0)
	assert_int(_run(0.12, _at(5.0, 0.0))).is_equal(0)
	assert_int(_run(0.3, _at(2.0, 0.0))).is_equal(0)


func test_hits_who_enters_during_the_active_part() -> void:
	_runner.request(MOVES.lights[0])
	assert_int(_run(0.35, _at(5.0, 0.0))).is_equal(0)
	assert_int(_run(0.3, _at(2.0, 0.0))).is_equal(1)


func test_hits_several_targets() -> void:
	var other: RefCounted = RefCounted.new()
	_runner.request(MOVES.lights[0])
	_runner.advance(0.35)
	assert_bool(_strikes.lands(_target, FRONT, _at(2.0, 0.0))).is_true()
	assert_bool(_strikes.lands(other, FRONT, _at(2.0, 20.0))).is_true()


func test_an_interrupted_strike_does_not_hit() -> void:
	_runner.request(MOVES.lights[0])
	_runner.advance(0.35)
	_runner.interrupt()
	assert_bool(_strikes.lands(_target, FRONT, _at(2.0, 0.0))).is_false()


func test_does_not_hit_while_paused() -> void:
	_runner.request(MOVES.lights[0])
	_runner.advance(0.35)
	_runner.paused = true
	assert_bool(_strikes.lands(_target, FRONT, _at(2.0, 0.0))).is_false()
	_runner.paused = false
	assert_bool(_strikes.lands(_target, FRONT, _at(2.0, 0.0))).is_true()


func test_a_roll_is_not_a_strike() -> void:
	_runner.request(ROLL)
	assert_int(_run(0.7, Vector3.ZERO)).is_equal(0)


## Counts the landings themselves, because a hurt player is protected from a second hit for a while.
func test_an_enemys_strike_lands_exactly_once_at_any_frame_rate(
		fps: int, test_parameters: Array = [[5], [10], [30], [60], [144]]) -> void:
	var rules: EnemyRules = SKELETON.duplicate()
	rules.attacks = [SKELETON.attacks[0]]
	var enemy: EnemyBrain = EnemyBrain.new(rules)
	# Shifts the steps, so at 5 FPS the whole active part is within one step.
	enemy.advance(0.05, _at(2.0, 0.0))
	var count: int = 0
	for i: int in roundi(1.2 * fps):
		enemy.advance(1.0 / fps, _at(2.0, 0.0))
		count += int(enemy.strikes.lands(_target, enemy.facing, _at(2.0, 0.0)))
	assert_int(count).is_equal(1)

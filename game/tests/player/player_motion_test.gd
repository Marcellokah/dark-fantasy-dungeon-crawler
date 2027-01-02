extends GdUnitTestSuite
## Criteria 37, 40, 41 and 42 of docs/specs/005-combat.md, without a scene.

const MOVES: WeaponMoves = preload("res://src/combat/sword_and_shield.tres")
const ROLL: CombatAction = preload("res://src/combat/actions/roll.tres")
const PARRY: CombatAction = preload("res://src/combat/actions/parry.tres")
const FRONT: Vector3 = Vector3.FORWARD
const RIGHT: Vector3 = Vector3.RIGHT

var _stamina: Stamina
var _runner: ActionRunner
var _defender: Defender
var _motion: PlayerMotion
var _at: Vector3


func before_test() -> void:
	var sheet: StatSheet = StatSheet.new({
		StatModifier.Stat.MAX_HEALTH: 120.0, StatModifier.Stat.MAX_STAMINA: 100.0,
		StatModifier.Stat.STAMINA_REGEN: 40.0,
	})
	_stamina = Stamina.new(sheet)
	_runner = ActionRunner.new(_stamina)
	_defender = Defender.new(Health.new(sheet), _stamina, _runner)
	_motion = PlayerMotion.new(MovementRules.new(), _defender, _stamina, _runner)
	_at = Vector3.ZERO


func _run(seconds: float, fps: int = 60) -> void:
	for i: int in roundi(seconds * fps):
		_at += _motion.advance(1.0 / fps)


func _look_angle(direction: Vector3) -> float:
	return rad_to_deg(_defender.facing.angle_to(direction))


func test_run_and_sprint_distance(sprint: bool, expected: float, fps: int, test_parameters: Array = [
	[false, 13.5, 30], [false, 13.5, 60], [false, 13.5, 144],
	[true, 19.5, 30], [true, 19.5, 60], [true, 19.5, 144],
]) -> void:
	_motion.wish = FRONT
	_stamina.sprint_held = sprint
	_run(3.0, fps)
	assert_float(_at.length()).is_equal_approx(expected, 0.2)


func test_roll_distance(wish: Vector3, direction: Vector3, fps: int, test_parameters: Array = [
	[RIGHT, RIGHT, 30], [RIGHT, RIGHT, 144], [Vector3.BACK * 0.5, Vector3.BACK, 60],
	[Vector3.ZERO, Vector3.BACK, 30], [Vector3.ZERO, Vector3.BACK, 144],
]) -> void:
	_motion.wish = wish
	_runner.request(ROLL)
	_motion.wish = Vector3.ZERO
	_run(1.0, fps)
	assert_float(_at.distance_to(direction * 4.0)).is_less(0.1)


func test_the_direction_of_a_roll_is_fixed_at_its_start() -> void:
	_motion.wish = RIGHT
	_runner.request(ROLL)
	_motion.wish = FRONT
	_run(0.6)
	assert_float(_at.z).is_equal_approx(0.0, 0.001)
	assert_float(_look_angle(RIGHT)).is_less(0.1)


func test_an_early_roll_goes_where_the_input_points_when_it_starts() -> void:
	_runner.request(PARRY)
	_run(0.6)
	_motion.wish = RIGHT
	_runner.request(ROLL)
	_motion.wish = FRONT
	_run(0.8)
	assert_float(_at.x).is_equal_approx(0.0, 0.001)
	assert_float(_at.z).is_less(-3.9)


func test_rolling_back_or_locked_on_keeps_the_direction(wish: Vector3, target: Vector3, test_parameters: Array = [
	[Vector3.ZERO, Vector3.ZERO], [Vector3.BACK, FRONT * 9.0], [RIGHT, FRONT * 9.0],
]) -> void:
	_motion.wish = wish
	_motion.target = target
	_runner.request(ROLL)
	_run(0.3)
	assert_float(_look_angle(FRONT)).is_less(0.1)


func test_attacks_step_forward(action: CombatAction, expected: float, fps: int, test_parameters: Array = [
	[MOVES.lights[0], 0.6, 30], [MOVES.lights[0], 0.6, 144], [MOVES.lights[1], 0.6, 60], [MOVES.lights[2], 0.6, 60],
	[MOVES.heavy, 1.0, 30], [MOVES.heavy, 1.0, 144], [MOVES.riposte, 0.0, 60], [PARRY, 0.0, 60],
]) -> void:
	_motion.wish = FRONT
	_runner.request(action)
	while _runner.is_busy():
		_at += _motion.advance(minf(1.0 / fps, maxf(0.0001, _runner.current.duration() - _runner.elapsed)))
	assert_float(-_at.z).is_equal_approx(expected, 0.05)


func test_no_movement_while_staggered() -> void:
	_motion.wish = RIGHT
	_runner.stagger(0.4)
	_run(0.4)
	assert_vector(_at).is_equal(Vector3.ZERO)
	assert_float(_look_angle(FRONT)).is_less(0.1)


func test_walks_for_the_rest_of_the_step_in_which_an_action_ends() -> void:
	_motion.wish = FRONT
	_runner.stagger(0.4)
	_at += _motion.advance(0.5)
	assert_float(-_at.z).is_equal_approx(0.45, 0.001)


func test_no_movement_while_a_hit_freezes_the_player() -> void:
	_motion.wish = FRONT
	_runner.request(MOVES.heavy)
	_runner.paused = true
	_run(0.2)
	assert_vector(_at).is_equal(Vector3.ZERO)


func test_steps_stop_before_an_enemy(aside: float, distance: float, expected: float, test_parameters: Array = [
	[0.0, 1.5, 0.5], [0.0, 0.8, 0.0], [0.6, 1.4, 0.6], [1.2, 1.0, 1.0], [0.0, -0.5, 1.0], [0.0, 5.0, 1.0],
]) -> void:
	var enemy: Vector3 = FRONT * distance + RIGHT * aside
	_runner.request(MOVES.heavy)
	for i: int in 60:
		_motion.obstacles = [enemy - _at]
		_at += _motion.advance(1.0 / 60)
	assert_float(-_at.z).is_equal_approx(expected, 0.001)


func test_turns_during_the_windup_only(late: bool, action: CombatAction, expected: float, test_parameters: Array = [
	[false, MOVES.lights[0], 90.0], [true, MOVES.lights[0], 0.0], [false, MOVES.heavy, 90.0], [true, MOVES.heavy, 0.0],
	# 0.08 seconds are enough for less than a third of it.
	[false, PARRY, 28.8], [true, PARRY, 0.0],
]) -> void:
	_runner.request(action)
	if late:
		_run(action.windup)
	_motion.wish = RIGHT
	while _runner.is_busy() and _runner.elapsed < action.duration() - 0.02:
		_motion.advance(1.0 / 60)
	assert_float(_look_angle(FRONT)).is_equal_approx(expected, 0.5)


func test_an_attack_hits_the_side_it_was_turned_to(late: bool, test_parameters: Array = [[false], [true]]) -> void:
	var skeleton: EnemyRules = preload("res://src/enemies/skeleton_swordsman/skeleton_swordsman.tres")
	var enemy: EnemyBrain = EnemyBrain.new(skeleton)
	var attacks: PlayerAttacks = PlayerAttacks.new(MOVES, _defender, _runner)
	attacks.light()
	for i: int in 30:
		_motion.wish = RIGHT if not late or _runner.phase() != ActionRunner.Phase.WINDUP else Vector3.ZERO
		_motion.advance(1.0 / 60)
		attacks.targets = {enemy: RIGHT * 2.0}
		attacks.settle()
	assert_int(enemy.health.current).is_equal(80 if late else 60)


func test_turns_in_an_arc_while_walking() -> void:
	_motion.wish = RIGHT
	_run(0.1)
	assert_float(_look_angle(FRONT)).is_equal_approx(72.0, 0.5)
	_run(0.1)
	assert_float(_look_angle(RIGHT)).is_less(0.1)


func test_the_raised_shield_turns_with_the_movement() -> void:
	_stamina.shield_held = true
	_motion.wish = Vector3.BACK + RIGHT * 0.01
	_run(0.3)
	assert_float(_look_angle(Vector3.BACK)).is_less(1.0)


func test_looks_at_the_target_while_walking_sideways() -> void:
	_motion.wish = RIGHT
	_motion.target = FRONT * 5.0
	_run(0.5)
	assert_float(_at.x).is_equal_approx(2.25, 0.01)
	assert_float(_look_angle(FRONT)).is_less(0.1)


func test_the_shield_is_stronger_than_sprinting() -> void:
	_motion.wish = FRONT
	_stamina.sprint_held = true
	_stamina.shield_held = true
	_run(2.0)
	assert_float(_at.length()).is_equal_approx(4.0, 0.1)
	assert_float(_stamina.current).is_equal(100.0)


func test_a_roll_out_of_a_recovery_keeps_its_distance(fps: int, test_parameters: Array = [[30], [60], [144]]) -> void:
	var light: CombatAction = MOVES.lights[0]
	_runner.request(light)
	_run(0.5, fps)
	_motion.wish = RIGHT
	_runner.request(ROLL)
	_run(0.2, fps)
	assert_object(_runner.current).is_same(ROLL)
	_motion.wish = Vector3.ZERO
	_run(0.8, fps)
	assert_float(_at.x).is_equal_approx(4.0, 0.1)

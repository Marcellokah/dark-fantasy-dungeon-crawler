extends GdUnitTestSuite
## Criteria 12 and 21 of docs/specs/010-hud.md.

var _health: Health
var _enemy: HudEnemyBar


func before_test() -> void:
	_health = Health.new(StatSheet.new({StatModifier.Stat.MAX_HEALTH: 80.0}))
	_enemy = HudEnemyBar.new(HudRules.new(), _health)


func _run(seconds: float) -> void:
	for i: int in roundi(seconds * 60.0):
		_enemy.advance(1.0 / 60.0)


func test_unhurt_enemy_has_no_bar() -> void:
	_run(1.0)
	assert_float(_enemy.opacity()).is_equal(0.0)


func test_hurt_enemy_keeps_its_bar_for_five_seconds() -> void:
	_health.hit(20.0)
	_run(0.1)
	assert_float(_enemy.opacity()).is_equal(1.0)
	assert_int(_enemy.bar.length()).is_equal(30)
	assert_int(_enemy.bar.red_end()).is_equal(23)
	_run(4.8)
	assert_float(_enemy.opacity()).is_equal(1.0)
	_run(0.35)
	assert_float(_enemy.opacity()).is_between(0.4, 0.6)
	_run(0.35)
	assert_float(_enemy.opacity()).is_equal(0.0)


func test_another_hit_restarts_the_time() -> void:
	_health.hit(20.0)
	_run(4.0)
	_health.hit(20.0)
	_run(4.9)
	assert_float(_enemy.opacity()).is_equal(1.0)


func test_yellow_part_runs_with_the_enemy_bar() -> void:
	_health.hit(20.0)
	_run(0.6)
	assert_int(_enemy.bar.yellow_end()).is_equal(30)
	_run(0.5)
	assert_int(_enemy.bar.yellow_end()).is_equal(23)


func test_target_has_a_bar_until_it_is_let_go() -> void:
	_enemy.targeted = true
	_run(10.0)
	assert_float(_enemy.opacity()).is_equal(1.0)
	_enemy.targeted = false
	_run(0.25)
	assert_float(_enemy.opacity()).is_between(0.4, 0.6)
	_run(0.35)
	assert_float(_enemy.opacity()).is_equal(0.0)


func test_time_since_the_hit_also_passes_while_targeted() -> void:
	_health.hit(20.0)
	_enemy.targeted = true
	_run(3.0)
	_enemy.targeted = false
	_run(1.9)
	assert_float(_enemy.opacity()).is_equal(1.0)
	_run(0.7)
	assert_float(_enemy.opacity()).is_equal(0.0)


func test_dead_enemy_keeps_its_bar_for_one_second() -> void:
	_health.hit(20.0)
	_run(1.0)
	_health.hit(60.0)
	_run(0.9)
	assert_float(_enemy.opacity()).is_equal(1.0)
	_run(0.7)
	assert_float(_enemy.opacity()).is_equal(0.0)


func test_dead_target_loses_its_bar_too() -> void:
	_enemy.targeted = true
	_run(1.0)
	_health.hit(80.0)
	_run(0.9)
	assert_float(_enemy.opacity()).is_equal(1.0)
	_run(0.7)
	assert_float(_enemy.opacity()).is_equal(0.0)

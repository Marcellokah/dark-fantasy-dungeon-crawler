extends GdUnitTestSuite
## Criteria 8-11, 24 and 25 of docs/specs/010-hud.md.

const MAX_HEALTH: StatModifier.Stat = StatModifier.Stat.MAX_HEALTH
const MAX_STAMINA: StatModifier.Stat = StatModifier.Stat.MAX_STAMINA
const ENEMY_RULES: EnemyRules = preload("res://src/enemies/skeleton_swordsman/skeleton_swordsman.tres")
const NEAR: Vector3 = Vector3(0.0, 0.0, -1.0)
const STEP: float = 1.0 / 60.0

var _sheet: StatSheet
var _health: Health
var _stamina: Stamina
var _pursuit: HudPursuit
var _hud: HudVisibility


func before_test() -> void:
	_sheet = StatSheet.new({MAX_HEALTH: 120.0, MAX_STAMINA: 100.0, StatModifier.Stat.STAMINA_REGEN: 40.0})
	_health = Health.new(_sheet)
	_stamina = Stamina.new(_sheet)
	_pursuit = HudPursuit.new()
	_new_hud()


## Starts hidden, whatever happened before.
func _new_hud() -> void:
	var rules: HudRules = HudRules.new()
	_hud = HudVisibility.new(rules, HudHealthBar.new(rules, _health), _stamina, _pursuit)


func _run(seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		_stamina.advance(STEP)
		_hud.advance(STEP)


func _enemies(count: int) -> Array[EnemyBrain]:
	var enemies: Array[EnemyBrain] = []
	for i: int in count:
		enemies.append(EnemyBrain.new(ENEMY_RULES))
	_pursuit.set_enemies(enemies)
	return enemies


func _assert_shown(health: float, stamina: float, rest: float) -> void:
	assert_array([_hud.health_opacity(), _hud.stamina_opacity(), _hud.rest_opacity()]) \
		.is_equal([health, stamina, rest])


func test_calm_room_shows_nothing() -> void:
	_enemies(2)
	_run(1.0)
	_assert_shown(0.0, 0.0, 0.0)


func test_fades_out_four_seconds_after_the_last_enemy_died() -> void:
	_health.hit(60.0)
	var enemies: Array[EnemyBrain] = _enemies(2)
	for enemy: EnemyBrain in enemies:
		enemy.advance(STEP, NEAR)
	_run(10.0)
	enemies[0].receive(1000.0)
	_run(10.0)
	_assert_shown(1.0, 1.0, 1.0)
	enemies[1].receive(1000.0)
	_run(3.9)
	_assert_shown(1.0, 1.0, 1.0)
	_run(0.35)
	assert_float(_hud.rest_opacity()).is_between(0.4, 0.6)
	_run(0.35)
	_assert_shown(0.0, 0.0, 0.0)


func test_an_enemy_that_notices_the_player_brings_it_back_at_once() -> void:
	var enemies: Array[EnemyBrain] = _enemies(2)
	_run(1.0)
	enemies[1].advance(STEP, NEAR)
	_run(0.1)
	_assert_shown(1.0, 1.0, 1.0)


func test_is_back_in_time_with_uneven_frames() -> void:
	_hud.target_locked = true
	# 90 FPS: the last whole frame within 0.1 seconds ends at 0.089.
	for i: int in 8:
		_hud.advance(1.0 / 90.0)
	_assert_shown(1.0, 1.0, 1.0)


func test_lock_on_counts_as_a_fight() -> void:
	_hud.target_locked = true
	_run(10.0)
	_assert_shown(1.0, 1.0, 1.0)
	_hud.target_locked = false
	_run(4.6)
	_assert_shown(0.0, 0.0, 0.0)


func test_enemies_that_went_back_are_no_pursuers() -> void:
	var enemies: Array[EnemyBrain] = _enemies(2)
	for enemy: EnemyBrain in enemies:
		enemy.advance(STEP, NEAR)
	assert_bool(_pursuit.is_chased()).is_true()
	_pursuit.enemies_returned()
	assert_bool(_pursuit.is_chased()).is_false()
	_run(1.0)
	_assert_shown(0.0, 0.0, 0.0)
	_pursuit.room_entered()
	_run(0.1)
	_assert_shown(1.0, 1.0, 1.0)


func test_enemy_that_went_back_unnoticing_can_notice_later() -> void:
	var enemies: Array[EnemyBrain] = _enemies(2)
	enemies[0].advance(STEP, NEAR)
	_pursuit.enemies_returned()
	assert_bool(_pursuit.is_chased()).is_false()
	enemies[1].advance(STEP, NEAR)
	assert_bool(_pursuit.is_chased()).is_true()


func test_next_room_replaces_the_enemies() -> void:
	var old: Array[EnemyBrain] = _enemies(1)
	old[0].advance(STEP, NEAR)
	_pursuit.enemies_returned()
	_enemies(1)
	assert_bool(_pursuit.is_chased()).is_false()
	_pursuit.set_enemies(old)
	assert_bool(_pursuit.is_chased()).is_true()


func test_low_health_keeps_only_the_health_bar() -> void:
	_health.hit(84.0)
	_run(10.0)
	_assert_shown(1.0, 0.0, 0.0)


func test_health_just_above_low_fades_out() -> void:
	_health.hit(83.0)
	_run(4.6)
	_assert_shown(0.0, 0.0, 0.0)


func test_low_health_brings_the_bar_up_by_itself() -> void:
	_health.hit(84.0)
	_new_hud()
	_run(0.1)
	_assert_shown(1.0, 0.0, 0.0)


func test_sprint_shows_only_the_stamina_bar() -> void:
	_stamina.moving = true
	_stamina.sprint_held = true
	_run(0.5)
	_assert_shown(0.0, 1.0, 0.0)


func test_stamina_bar_leaves_after_refilling() -> void:
	_stamina.spend(40.0)
	# The pause, then 40 points at 40 per second.
	var refill: float = _stamina.rules.refill_delay + 1.0
	_run(refill + 3.8)
	_assert_shown(0.0, 1.0, 0.0)
	_run(0.9)
	_assert_shown(0.0, 0.0, 0.0)


func test_refilling_alone_shows_the_stamina_bar() -> void:
	_stamina.spend(40.0)
	_new_hud()
	_run(_stamina.rules.refill_delay + 0.3)
	_assert_shown(0.0, 1.0, 0.0)
	_run(0.8 + 4.6)
	_assert_shown(0.0, 0.0, 0.0)


func test_smaller_maximum_shows_nothing() -> void:
	_sheet = StatSheet.new({MAX_HEALTH: 100.0, MAX_STAMINA: 100.0})
	_health = Health.new(_sheet)
	_stamina = Stamina.new(_sheet)
	_health.add_and_grow(&"food", [StatModifier.percent(MAX_HEALTH, 0.15), StatModifier.flat(MAX_STAMINA, 20.0)])
	_stamina.current = 120.0
	_health.hit(5.0)
	_new_hud()
	_run(0.5)
	_sheet.remove(&"food")
	assert_int(_health.current).is_equal(100)
	assert_float(_stamina.current).is_equal(100.0)
	_run(0.5)
	_assert_shown(0.0, 0.0, 0.0)


func test_a_hit_outside_a_fight_shows_everything_for_a_while() -> void:
	_health.hit(10.0)
	_run(0.1)
	_assert_shown(1.0, 1.0, 1.0)
	_run(3.8)
	_assert_shown(1.0, 1.0, 1.0)
	_run(0.7)
	_assert_shown(0.0, 0.0, 0.0)


func test_events_show_everything_for_a_while() -> void:
	_hud.notify()
	_run(3.9)
	_assert_shown(1.0, 1.0, 1.0)
	_run(0.7)
	_assert_shown(0.0, 0.0, 0.0)


func test_open_menu_keeps_what_was_visible() -> void:
	_hud.notify()
	_run(3.0)
	_hud.menu_open = true
	_run(10.0)
	_assert_shown(1.0, 1.0, 1.0)
	_hud.menu_open = false
	_run(0.9)
	_assert_shown(1.0, 1.0, 1.0)
	_run(0.7)
	_assert_shown(0.0, 0.0, 0.0)


func test_menu_stops_a_running_fade() -> void:
	_hud.notify()
	_run(4.25)
	var before: float = _hud.rest_opacity()
	assert_float(before).is_between(0.4, 0.6)
	_hud.menu_open = true
	_run(10.0)
	assert_float(_hud.rest_opacity()).is_equal(before)


func test_open_menu_keeps_a_hidden_hud_hidden() -> void:
	_hud.menu_open = true
	_hud.notify()
	_stamina.spend(40.0)
	_run(3.0)
	_assert_shown(0.0, 0.0, 0.0)
	_hud.menu_open = false
	_run(1.0)
	_assert_shown(0.0, 0.0, 0.0)


func test_fight_or_hit_shows_the_hud_under_an_open_menu() -> void:
	_hud.menu_open = true
	_run(1.0)
	var enemies: Array[EnemyBrain] = _enemies(1)
	enemies[0].advance(STEP, NEAR)
	_run(0.1)
	_assert_shown(1.0, 1.0, 1.0)
	before_test()
	_hud.menu_open = true
	_health.hit(10.0)
	_run(0.1)
	_assert_shown(1.0, 1.0, 1.0)
	_run(10.0)
	_assert_shown(1.0, 1.0, 1.0)


func test_an_event_under_an_open_menu_restarts_the_time_of_a_visible_hud() -> void:
	_hud.notify()
	_run(3.9)
	_hud.menu_open = true
	_run(1.0)
	_hud.notify()
	_run(0.5)
	_hud.menu_open = false
	_run(1.0)
	_assert_shown(1.0, 1.0, 1.0)


func test_stamina_under_an_open_menu_restarts_only_its_own_visible_bar() -> void:
	_hud.notify()
	_run(3.9)
	_hud.menu_open = true
	_stamina.spend(1.0)
	_run(0.5)
	_hud.menu_open = false
	_run(1.0)
	_assert_shown(0.0, 1.0, 0.0)


func test_low_health_shows_its_bar_under_an_open_menu() -> void:
	_health.hit(83.0)
	_run(5.0)
	_assert_shown(0.0, 0.0, 0.0)
	_hud.menu_open = true
	_sheet.add(&"armour", [StatModifier.flat(MAX_HEALTH, 20.0)])
	_run(0.1)
	_assert_shown(1.0, 0.0, 0.0)

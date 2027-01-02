extends GdUnitTestSuite
## Criteria 13, 14 and 16 of docs/specs/008-room-generation.md.

const RULES: FightRules = preload("res://src/rooms/fight_rules.tres")
const STEP: float = 1.0 / 60.0
const NONE: SpecialPlan.Ambush = SpecialPlan.Ambush.NONE
const CLOSING: SpecialPlan.Ambush = SpecialPlan.Ambush.CLOSING_DOOR
const RISING: SpecialPlan.Ambush = SpecialPlan.Ambush.RISING_DEAD

var _enemies: Array[Health] = []
var _events: Array[String] = []


func test_the_way_on_opens_after_the_last_enemy() -> void:
	var fight: RoomFight = _fight(2, NONE)
	_kill(0)
	_pass(fight, 3.0)
	assert_bool(fight.is_won()).is_false()
	assert_int(fight.living()).is_equal(1)
	_kill(1)
	_pass(fight, 0.4)
	assert_bool(fight.is_won()).is_false()
	_pass(fight, 0.6)
	assert_bool(fight.is_won()).is_true()
	_pass(fight, 10.0, 0)
	assert_array(_events).is_equal(["won"])
	assert_bool(fight.is_entrance_open()).is_true()


func test_living_enemies_heal_after_five_seconds_alone() -> void:
	var fight: RoomFight = _fight(3, NONE)
	_kill(0)
	_enemies[1].hit(30.0)
	_pass(fight, 1.0)
	_pass(fight, 4.0, 0)
	assert_array(_health()).is_equal([0, 70, 100])
	# Coming back starts the count again.
	_pass(fight, STEP)
	_pass(fight, 4.0, 0)
	assert_array(_health()).is_equal([0, 70, 100])
	assert_array(_events).is_empty()
	_pass(fight, 1.0, 0)
	assert_array(_health()).is_equal([0, 100, 100])
	assert_int(fight.living()).is_equal(2)
	_pass(fight, 20.0, 0)
	assert_array(_events).is_equal(["returned"])


func test_enemies_hurt_from_outside_heal_again() -> void:
	var fight: RoomFight = _fight(3, NONE)
	_kill(0)
	_pass(fight, 6.0, 0)
	assert_array(_events).is_equal(["returned"])
	_enemies[1].hit(30.0)
	_pass(fight, 1.0, 0)
	assert_array(_health()).is_equal([0, 100, 100])
	assert_array(_events).is_equal(["returned", "returned"])


func test_one_player_inside_is_enough_to_keep_the_damage() -> void:
	var fight: RoomFight = _fight(3, NONE)
	_enemies[1].hit(30.0)
	_pass(fight, 10.0, 1, 2)
	assert_array(_health()).is_equal([100, 70, 100])


func test_enemies_can_return_again() -> void:
	var fight: RoomFight = _fight(1, NONE)
	for i: int in 2:
		_enemies[0].hit(30.0)
		_pass(fight, 1.0)
		_pass(fight, 5.0, 0)
		assert_array(_health()).is_equal([100])
	assert_array(_events).is_equal(["returned", "returned"])


func test_at_most_half_of_the_enemies_hide(
		enemies: int, hidden: Array, test_parameters: Array = [[3, [2]], [4, [2, 3]], [5, [3, 4]], [6, [3, 4, 5]], [7, [4, 5, 6]], [8, [4, 5, 6, 7]]]) -> void:
	for kind: SpecialPlan.Ambush in [CLOSING, RISING]:
		assert_array(_setup(enemies, kind).hidden).is_equal(hidden)
	assert_array(_setup(enemies, NONE).hidden).is_empty()


func test_every_ambush_has_two_or_three_different_signs() -> void:
	var seen: Dictionary[int, bool] = {}
	var amounts: Dictionary[int, bool] = {}
	for random_seed: int in 100:
		var signs: Array[AmbushSetup.Sign] = _setup(6, CLOSING, random_seed).signs
		amounts[signs.size()] = true
		for one: AmbushSetup.Sign in signs:
			seen[one] = true
			assert_int(signs.count(one)).is_equal(1)
	assert_array(amounts.keys()).contains_exactly_in_any_order([2, 3])
	assert_int(seen.size()).is_equal(4)
	assert_array(_setup(6, NONE).signs).is_empty()


func test_the_door_closes_when_a_player_reaches_the_middle() -> void:
	var fight: RoomFight = _fight(6, CLOSING)
	_pass(fight, 5.0)
	assert_bool(fight.is_entrance_open()).is_true()
	assert_bool(fight.is_hidden(3)).is_true()
	assert_bool(fight.is_hidden(2)).is_false()
	assert_bool(fight.may_hit()).is_true()
	_pass(fight, STEP, 1, 1, true)
	assert_array(_events).is_equal(["ambush"])
	assert_bool(fight.is_entrance_open()).is_false()
	assert_bool(fight.is_hidden(3)).is_false()
	for i: int in 5:
		_kill(i)
	_pass(fight, 5.0)
	assert_bool(fight.is_entrance_open()).is_false()
	_kill(5)
	_pass(fight, 1.0)
	assert_bool(fight.is_entrance_open()).is_true()
	assert_bool(fight.is_won()).is_true()
	assert_array(_events).is_equal(["ambush", "won"])


func test_no_strike_lands_right_after_the_start() -> void:
	for kind: SpecialPlan.Ambush in [CLOSING, RISING]:
		var fight: RoomFight = _fight(6, kind)
		_kill(0)
		_kill(1)
		_pass(fight, STEP, 1, 1, true)
		assert_array(_events).is_equal(["ambush"])
		_pass(fight, 1.4, 1, 1, true)
		assert_bool(fight.may_hit()).is_false()
		_pass(fight, 0.1, 1, 1, true)
		assert_bool(fight.may_hit()).is_true()


func test_the_door_waits_for_both_players() -> void:
	var fight: RoomFight = _fight(6, CLOSING)
	_pass(fight, 5.0, 1, 2, true)
	assert_array(_events).is_empty()
	# Even if all enemies that can be seen are dead.
	for i: int in 3:
		_kill(i)
	_pass(fight, 5.0, 1, 2, true)
	assert_array(_events).is_empty()
	assert_bool(fight.is_won()).is_false()
	_pass(fight, STEP, 2, 2, false)
	assert_array(_events).is_equal(["ambush"])


func test_the_door_does_not_wait_for_a_dead_player() -> void:
	var fight: RoomFight = _fight(6, CLOSING)
	for i: int in 3:
		_kill(i)
	_pass(fight, 5.0, 1, 2)
	assert_array(_events).is_empty()
	_pass(fight, STEP, 1, 1)
	assert_array(_events).is_equal(["ambush"])


func test_the_fallen_rise_when_half_of_the_others_are_dead() -> void:
	var fight: RoomFight = _fight(6, RISING)
	_kill(0)
	_pass(fight, 5.0, 1, 1, true)
	assert_array(_events).is_empty()
	_kill(1)
	_pass(fight, STEP, 1, 2)
	assert_array(_events).is_equal(["ambush"])
	assert_bool(fight.is_entrance_open()).is_true()
	# It does not start again after the players have left.
	_pass(fight, 6.0, 0)
	_pass(fight, 6.0)
	assert_array(_events).is_equal(["ambush", "returned"])
	assert_bool(fight.is_hidden(5)).is_false()


func test_no_ambush_starts_when_the_hidden_ones_are_dead() -> void:
	for kind: SpecialPlan.Ambush in [CLOSING, RISING]:
		var fight: RoomFight = _fight(6, kind)
		for i: int in 6:
			_kill(i)
		_pass(fight, 1.0, 1, 1, true)
		assert_array(_events).is_equal(["won"])


func test_nothing_gives_an_ambush_away_when_nobody_hides() -> void:
	assert_array(_setup(1, CLOSING).hidden).is_empty()
	assert_array(_setup(1, CLOSING).signs).is_empty()


func test_nothing_rises_in_an_empty_room() -> void:
	var fight: RoomFight = _fight(4, RISING)
	_kill(0)
	_kill(1)
	_pass(fight, 3.0, 0)
	assert_array(_events).is_empty()


func _fight(enemies: int, kind: SpecialPlan.Ambush) -> RoomFight:
	_enemies.clear()
	_events.clear()
	for i: int in enemies:
		_enemies.append(Health.new(StatSheet.new({StatModifier.Stat.MAX_HEALTH: 100.0})))
	var fight: RoomFight = RoomFight.new(RULES, _enemies, _setup(enemies, kind))
	fight.ambush_started.connect(func() -> void: _events.append("ambush"))
	fight.enemies_returned.connect(func() -> void: _events.append("returned"))
	fight.won.connect(func() -> void: _events.append("won"))
	return fight


func _setup(enemies: int, kind: SpecialPlan.Ambush, random_seed: int = 1) -> AmbushSetup:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = random_seed
	return AmbushSetup.create(kind, enemies, RULES, random)


func _pass(fight: RoomFight, seconds: float, inside: int = 1, players: int = 1, at_middle: bool = false) -> void:
	for i: int in roundi(seconds / STEP):
		fight.advance(STEP, inside, players, at_middle)


func _kill(enemy: int) -> void:
	_enemies[enemy].hit(100000.0)


func _health() -> Array[int]:
	var all: Array[int] = []
	for health: Health in _enemies:
		all.append(health.current)
	return all

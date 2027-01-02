extends GdUnitTestSuite
## Criteria 1, 18, 21, 27, 28 and 29 of docs/specs/002-progression.md.

const LEVEL: String = "res://scenes/main.tscn"
const PATH: String = "user://test_run_state.json"
const ROOMS: int = 8
const RUNNING: RunState.Result = RunState.Result.RUNNING
const WON: RunState.Result = RunState.Result.WON
const LOST: RunState.Result = RunState.Result.LOST

var _healing: Plant = RunPlayer.BREWING.plant(&"bloodmoss")


func after_test() -> void:
	DirAccess.remove_absolute(PATH)


func _player(lasting: LastingProgress = LastingProgress.new(LEVEL)) -> RunPlayer:
	return RunPlayer.new(lasting, &"paladin", &"sword_and_shield")


func _pool() -> Array[EnemyKind]:
	var pool: Array[EnemyKind] = []
	for points: int in [1, 2, 3]:
		var kind: EnemyKind = EnemyKind.new()
		kind.points = points
		pool.append(kind)
	return pool


func _ends(run: RunState) -> Array[RunState.Result]:
	var seen: Array[RunState.Result] = []
	run.ended.connect(func(result: RunState.Result) -> void: seen.append(result))
	return seen


## Never endless, also when the run is over by mistake.
func _go_to_boss(run: RunState) -> void:
	for i: int in ROOMS:
		if run.room_kind() != RunRules.Room.BOSS:
			run.enter_next_room()
	assert_int(run.room_kind()).is_equal(RunRules.Room.BOSS)


func _go_to_last_boss(run: RunState) -> void:
	for area: int in RunRules.AREAS - 1:
		_go_to_boss(run)
		run.enter_next_room()
	_go_to_boss(run)


## Everything a player can get in the room where the run is.
func _clear_room(run: RunState) -> void:
	var kind: RunRules.Room = run.room_kind()
	if kind in [RunRules.Room.NORMAL, RunRules.Room.ELITE]:
		var plan: EncounterPlan = EncounterPlan.new(RunState.ENCOUNTER_RULES, run.plan)
		for share: int in plan.encounter(run.area, run.room, run.door, false, run.players.size(), _pool()).rewards:
			run.reward_enemy(share)
	if kind == RunRules.Room.ELITE:
		run.reward_elite()
	if kind == RunRules.Room.BOSS:
		run.reward_boss()


func test_death_takes_what_belongs_to_the_run_and_keeps_the_saved_progress() -> void:
	var save: SaveGame = SaveGame.new(PATH)
	save.create(LEVEL)
	var player: RunPlayer = _player(save.load_progress())
	var run: RunState = RunState.new(1, [player])
	var ends: Array[RunState.Result] = _ends(run)
	var items: ItemGenerator = ItemGenerator.new(preload("res://src/items/item_rules.tres"))
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	for i: int in 2:
		player.inventory.pick_up(items.armor(0, ItemRules.Rarity.COMMON, random))
	player.inventory.equip(player.inventory.grid_items()[0])
	player.inventory.pick_up(items.rune(0, ItemRules.Rarity.COMMON, random))
	player.pouch.add(_healing, 3)
	run.reward_elite()
	run.reward_enemy(70)
	assert_int(player.embers.amount).is_equal(120)
	player.health.hit(1000.0)
	assert_array(ends).is_equal([LOST])
	assert_int(run.result).is_equal(LOST)
	assert_array(player.inventory.grid_items() + player.inventory.worn_items()).is_empty()
	assert_int(player.pouch.count(_healing)).is_equal(0)
	assert_int(player.embers.amount).is_equal(0)
	var saved: LastingProgress = save.load_progress()
	assert_int(saved.character(&"paladin").total_xp).is_equal(120)
	assert_int(saved.weapons.essence).is_equal(1)


func test_whoever_hears_the_end_sees_the_losses() -> void:
	var player: RunPlayer = _player()
	var run: RunState = RunState.new(1, [player])
	var seen: Array[int] = []
	run.reward_enemy(50)
	run.ended.connect(func(result: RunState.Result) -> void: seen.append_array([player.embers.amount, run.result, result]))
	player.health.hit(1000.0)
	assert_array(seen).is_equal([0, LOST, LOST])


func test_nothing_is_earned_after_the_end() -> void:
	var lasting: LastingProgress = LastingProgress.new(LEVEL)
	var player: RunPlayer = _player(lasting)
	var run: RunState = RunState.new(1, [player])
	var ends: Array[RunState.Result] = _ends(run)
	_go_to_last_boss(run)
	player.health.hit(1000.0)
	assert_int(run.reward_boss().xp).is_equal(0)
	run.reward_enemy(50)
	assert_int(lasting.character(&"paladin").total_xp).is_equal(0)
	assert_int(lasting.weapons.essence).is_equal(0)
	assert_int(player.embers.amount).is_equal(0)
	assert_array(ends).is_equal([LOST])


func test_a_full_run_gives_the_rewards_of_the_table_and_ten_upgrades() -> void:
	for run_seed: int in 40:
		var lasting: LastingProgress = LastingProgress.new(LEVEL)
		var player: RunPlayer = _player(lasting)
		var run: RunState = RunState.new(run_seed, [player])
		var bought: Array[int] = []
		var earned: int = 0
		for i: int in ROOMS * RunRules.AREAS:
			if run.room_kind() == RunRules.Room.REST:
				var before: int = bought.size()
				while _buy_any(player.embers):
					bought.append(run.area)
				assert_int(bought.size()).override_failure_message("seed %d, area %d" % [run_seed, run.area]) \
						.is_greater(before)
			var embers: int = player.embers.amount
			_clear_room(run)
			if run.result != RUNNING:
				break
			earned += player.embers.amount - embers
			run.enter_next_room()
		assert_int(run.result).is_equal(WON)
		assert_int(run.area).is_equal(2)
		assert_int(bought.size()).is_equal(10)
		assert_int(earned).is_equal(1040)
		assert_int(lasting.character(&"paladin").total_xp).is_equal(1290)
		assert_int(lasting.weapons.essence).is_equal(14)


func _buy_any(embers: Embers) -> bool:
	return embers.upgrades().any(func(upgrade: StatModifier) -> bool: return embers.buy(upgrade))


func test_what_the_elite_and_the_bosses_give() -> void:
	for count: int in [1, 2]:
		var players: Array[RunPlayer] = []
		for i: int in count:
			players.append(_player())
		var run: RunState = RunState.new(3, players)
		_assert_reward(run.reward_elite(), [50, 50, 1, count, count, ItemRules.Rarity.UNCOMMON])
		_go_to_boss(run)
		_assert_reward(run.reward_boss(), [150, 100, 3, count, count, ItemRules.Rarity.RARE])
		run.enter_next_room()
		_go_to_boss(run)
		_assert_reward(run.reward_boss(), [150, 100, 3, count, count, ItemRules.Rarity.RARE])
		run.enter_next_room()
		_go_to_boss(run)
		assert_int(run.result).is_equal(RUNNING)
		_assert_reward(run.reward_boss(), [150, 0, 5, 0, 0, ItemRules.Rarity.COMMON])
		assert_int(run.result).is_equal(WON)


## XP, embers, essence, runes, armor, and the worst armor.
func _assert_reward(reward: Reward, expected: Array) -> void:
	assert_array([reward.xp, reward.embers, reward.essence, reward.runes, reward.armor, reward.armor_minimum]) \
			.is_equal(expected)


func test_the_last_boss_ends_the_run_once() -> void:
	var lasting: LastingProgress = LastingProgress.new(LEVEL)
	var player: RunPlayer = _player(lasting)
	var run: RunState = RunState.new(5, [player])
	var ends: Array[RunState.Result] = _ends(run)
	player.embers.gain(30)
	_go_to_last_boss(run)
	run.reward_boss()
	# Killed by it in the same moment: it is still a victory.
	player.health.hit(1000.0)
	run.reward_boss()
	assert_array(ends).is_equal([WON])
	assert_int(lasting.character(&"paladin").total_xp).is_equal(150)
	assert_int(lasting.weapons.essence).is_equal(5)
	assert_int(player.embers.amount).is_equal(0)
	var room: int = run.room
	run.enter_next_room()
	assert_int(run.room).is_equal(room)
	assert_int(run.area).is_equal(2)


func test_both_players_get_all_embers_xp_and_essence() -> void:
	var first: LastingProgress = LastingProgress.new(LEVEL)
	var second: LastingProgress = LastingProgress.new(LEVEL)
	var players: Array[RunPlayer] = [_player(first), RunPlayer.new(second, &"mage", &"staff")]
	var run: RunState = RunState.new(1, players)
	# Also who lies on the ground.
	players[1].health.hit(1000.0)
	_go_to_boss(run)
	run.reward_boss()
	for player: RunPlayer in players:
		assert_int(player.embers.amount).is_equal(100)
	assert_int(first.character(&"paladin").total_xp).is_equal(150)
	assert_int(second.character(&"mage").total_xp).is_equal(150)
	assert_int(first.weapons.essence).is_equal(3)
	assert_int(second.weapons.essence).is_equal(3)


func test_the_run_goes_on_while_one_of_two_stands(
		first_dies: bool, test_parameters: Array = [[false], [true]]) -> void:
	var players: Array[RunPlayer] = [_player(), _player()]
	var run: RunState = RunState.new(1, players)
	var ends: Array[RunState.Result] = _ends(run)
	players[0].embers.gain(10)
	players[0].health.hit(1000.0)
	if first_dies:
		players[0].revival.advance(30.0)
		assert_int(players[0].revival.state).is_equal(Revival.State.DEAD)
	assert_array(ends).is_empty()
	assert_int(run.result).is_equal(RUNNING)
	assert_int(players[0].embers.amount).is_equal(10)
	players[1].health.hit(1000.0)
	assert_array(ends).is_equal([LOST])
	assert_int(players[0].embers.amount).is_equal(0)


func test_a_revived_player_keeps_the_run_going() -> void:
	var players: Array[RunPlayer] = [_player(), _player()]
	var run: RunState = RunState.new(1, players)
	players[0].health.hit(1000.0)
	players[0].revival.advance(3.0, true, 1.0)
	players[1].health.hit(1000.0)
	assert_int(run.result).is_equal(RUNNING)
	players[0].health.hit(1000.0)
	assert_int(run.result).is_equal(LOST)


func test_a_new_run_starts_empty_after_a_full_one() -> void:
	var lasting: LastingProgress = LastingProgress.new(LEVEL)
	var earlier: RunPlayer = _player(lasting)
	var run: RunState = RunState.new(1, [earlier])
	for plant: Plant in RunPlayer.BREWING.plants:
		earlier.pouch.add(plant, 5)
		earlier.cooking.brew(plant)
	earlier.embers.gain(200)
	earlier.health.hit(1000.0)
	assert_int(run.result).is_equal(LOST)
	var next: RunPlayer = _player(lasting)
	for player: RunPlayer in [earlier, next]:
		assert_int(player.belt.size()).is_equal(0)
		for plant: Plant in RunPlayer.BREWING.plants:
			assert_int(player.pouch.count(plant)).is_equal(0)
	assert_int(next.embers.amount).is_equal(0)
	assert_int(next.health.current).is_equal(120)


func test_walks_through_every_room_and_zone_of_the_plan() -> void:
	for run_seed: int in 20:
		var run: RunState = RunState.new(run_seed, [_player()])
		assert_str(run.zone).is_equal(run.plan.first_zone())
		for area: int in RunRules.AREAS:
			var rooms: Array[RunRules.Room] = run.plan.rooms(area)
			for room: int in rooms.size():
				assert_array([run.area, run.room, run.room_kind()]).is_equal([area, room, rooms[room]])
				assert_int(run.door).is_equal(0 if room == 0 else 1)
				assert_array(run.room_plants()).is_equal(run.plants.plants(area, room, run.door, 1))
				if area < 2 or room < rooms.size() - 1:
					run.enter_next_room(1)
			if area < 2:
				assert_str(run.zone).is_equal(run.plan.next_zones(area)[1])


func test_only_a_rest_room_ends_the_food_of_everyone() -> void:
	var players: Array[RunPlayer] = [_player(), _player()]
	var run: RunState = RunState.new(1, players)
	for i: int in ROOMS - 1:
		for player: RunPlayer in players:
			player.pouch.add(_healing)
			player.cooking.eat(_healing)
		run.enter_next_room()
		for player: RunPlayer in players:
			assert_int(player.foods.active().size()).is_equal(0 if run.room_kind() == RunRules.Room.REST else 1)
	assert_int(run.room_kind()).is_equal(RunRules.Room.BOSS)

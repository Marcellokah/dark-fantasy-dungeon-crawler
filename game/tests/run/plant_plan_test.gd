extends GdUnitTestSuite
## Criterion 20 of docs/specs/002-progression.md, and where the plants of a run come from.

const HEALING: StringName = &"bloodmoss"
const OTHERS: Array[StringName] = [&"ashroot", &"bonebloom", &"mistgrass", &"moonberry"]
const RUNS: int = 300


func _run(run_seed: int) -> RunState:
	return RunState.new(run_seed, [])


func _is_fight(kind: RunRules.Room) -> bool:
	return kind in [RunRules.Room.NORMAL, RunRules.Room.ELITE]


func _ids(plants: Array[Plant]) -> Array[StringName]:
	var ids: Array[StringName] = []
	for plant: Plant in plants:
		ids.append(plant.id)
	return ids


func test_a_run_has_six_healing_plants_and_eighteen_others_for_each_player() -> void:
	for run_seed: int in RUNS:
		var run: RunState = _run(run_seed)
		for players: int in [1, 2]:
			var healing: int = 0
			var others: int = 0
			for area: int in RunRules.AREAS:
				var with_healing: int = 0
				for room: int in run.plan.rooms(area).size():
					var ids: Array[StringName] = _ids(run.plants.plants(area, room, 0, players))
					if not _is_fight(run.plan.rooms(area)[room]):
						assert_array(ids).is_empty()
					var found: int = ids.count(HEALING)
					assert_array([0, players]).contains([found])
					with_healing += 1 if found > 0 else 0
					healing += found
					others += ids.size() - found
				assert_int(with_healing).is_equal(2)
			assert_int(healing).is_equal(6 * players)
			assert_int(others).is_equal(18 * players)


func test_normal_rooms_grow_what_their_door_shows() -> void:
	for run_seed: int in 50:
		var run: RunState = _run(run_seed)
		for area: int in RunRules.AREAS:
			for room: int in run.plan.rooms(area).size():
				if run.plan.rooms(area)[room] != RunRules.Room.NORMAL:
					continue
				var offers: Array[DoorOffer] = run.doors.offers(area, room)
				for door: int in offers.size():
					var ids: Array[StringName] = _ids(run.plants.plants(area, room, door, 2))
					assert_array(ids.slice(0, 2)).is_equal([offers[door].plant, offers[door].plant])


func test_healing_plants_do_not_depend_on_the_door() -> void:
	for run_seed: int in 50:
		var run: RunState = _run(run_seed)
		for room: int in range(1, run.plan.rooms(0).size()):
			if _is_fight(run.plan.rooms(0)[room]):
				assert_int(_ids(run.plants.plants(0, room, 0, 1)).count(HEALING)) \
						.is_equal(_ids(run.plants.plants(0, room, 1, 1)).count(HEALING))


func test_every_pair_of_fights_can_have_the_healing_plants_in_every_area() -> void:
	var counts: Dictionary[String, int] = {}
	var areas: Dictionary[String, bool] = {}
	for run_seed: int in 2000:
		var run: RunState = _run(run_seed)
		var all: Array[String] = []
		for area: int in 2:
			var fights: Array[int] = []
			for room: int in run.plan.rooms(area).size():
				if _is_fight(run.plan.rooms(area)[room]):
					fights.append(room)
			var pair: Array[int] = []
			for room: int in run.plants.healing_rooms(area):
				pair.append(fights.find(room))
			pair.sort()
			all.append(str(pair))
		counts[all[0]] = counts.get(all[0], 0) + 1
		areas[all[0] + all[1]] = true
	# Ten pairs of five fights, 200 each on average. Two areas do not follow each other.
	assert_int(counts.size()).is_equal(10)
	for pair: String in counts:
		assert_int(counts[pair]).override_failure_message("%s: %d" % [pair, counts[pair]]).is_between(140, 260)
	assert_int(areas.size()).is_equal(100)


func test_the_elite_room_has_every_mix_of_the_other_plants() -> void:
	var mixes: Dictionary[Array, bool] = {}
	var differs_by_door: bool = false
	for run_seed: int in 500:
		var run: RunState = _run(run_seed)
		var room: int = run.plan.rooms(1).find(RunRules.Room.ELITE)
		var left: Array[StringName] = _ids(run.plants.plants(1, room, 0, 1)).slice(0, 2)
		assert_bool(left.all(func(id: StringName) -> bool: return id in OTHERS)).is_true()
		mixes[left] = true
		differs_by_door = differs_by_door or left != _ids(run.plants.plants(1, room, 1, 1)).slice(0, 2)
	assert_int(mixes.size()).is_equal(16)
	assert_bool(differs_by_door).is_true()


func test_two_players_find_every_plant_twice() -> void:
	for run_seed: int in 50:
		var run: RunState = _run(run_seed)
		for room: int in run.plan.rooms(2).size():
			var alone: Array[StringName] = _ids(run.plants.plants(2, room, 0, 1))
			var doubled: Array[StringName] = alone + alone
			assert_array(_ids(run.plants.plants(2, room, 0, 2))).contains_exactly_in_any_order(doubled)


func test_the_same_seed_grows_the_same_plants() -> void:
	for run_seed: int in 20:
		for room: int in 8:
			assert_array(_ids(_run(run_seed).plants.plants(0, room, 0, 1))) \
					.is_equal(_ids(_run(run_seed).plants.plants(0, room, 0, 1)))

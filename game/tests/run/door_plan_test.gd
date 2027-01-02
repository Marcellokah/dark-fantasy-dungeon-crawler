extends GdUnitTestSuite
## Criteria 4 and 5 of docs/specs/008-room-generation.md, and the other rules of the doors.

const RUN_RULES: RunRules = preload("res://src/run/run_rules.tres")
const RULES: DoorRules = preload("res://src/run/door_rules.tres")
const PLANTS: Array[StringName] = [&"ashroot", &"bonebloom", &"mistgrass", &"moonberry"]
const ELITES: Array[StringName] = [&"first", &"second", &"third"]
const NORMAL: RunRules.Room = RunRules.Room.NORMAL
const ELITE: RunRules.Room = RunRules.Room.ELITE
const REST: RunRules.Room = RunRules.Room.REST
const BOSS: RunRules.Room = RunRules.Room.BOSS
const ORDER_D: Array[RunRules.Room] = [NORMAL, NORMAL, NORMAL, REST, ELITE, NORMAL, REST, BOSS]


func test_ten_thousand_pairs_of_doors() -> void:
	var pairs: int = 0
	var armor: int = 0
	var plants: Dictionary[StringName, int] = {}
	var run_seed: int = 0
	while pairs < 10000:
		var run: RunPlan = _run(run_seed)
		for room: int in _rooms_with_choice(run.rooms(0)):
			var doors: Array[DoorOffer] = _doors(run).offers(0, room)
			assert_int(doors.size()).is_equal(2)
			assert_bool(doors[0].item == doors[1].item and doors[0].plant == doors[1].plant).is_false()
			for door: DoorOffer in doors:
				armor += 1 if door.item == DoorOffer.Item.ARMOR else 0
				plants[door.plant] = plants.get(door.plant, 0) + 1
			pairs += 1
		run_seed += 1
	assert_float(armor / (2.0 * pairs)).is_equal_approx(0.7, 0.015)
	assert_array(plants.keys()).contains_exactly_in_any_order(PLANTS)
	for plant: StringName in plants:
		assert_float(plants[plant] / (2.0 * pairs)).is_equal_approx(0.25, 0.015)


func test_hard_doors_of_ten_thousand_areas() -> void:
	var areas_with: Dictionary[int, int] = {1: 0, 2: 0}
	var on_side: Array[int] = [0, 0]
	for i: int in 10000:
		@warning_ignore("integer_division")
		var run: RunPlan = _run(i / RunRules.AREAS)
		var area: int = i % RunRules.AREAS
		var rooms: Array[RunRules.Room] = run.rooms(area)
		var plan: DoorPlan = _doors(run)
		var hard: Array[int] = []
		for room: int in rooms.size():
			var doors: Array[DoorOffer] = plan.offers(area, room, ELITES)
			var sides: Array = range(doors.size()).filter(func(side: int) -> bool: return doors[side].hard)
			assert_int(sides.size()).is_less_equal(1)
			if sides.is_empty():
				continue
			assert_int(doors.size()).is_equal(2)
			assert_int(rooms[room]).is_equal(NORMAL)
			assert_int(rooms[room - 1]).is_not_equal(ELITE)
			assert_bool(hard.has(room - 1)).is_false()
			hard.append(room)
			on_side[sides[0]] += 1
		assert_array(plan.hard_rooms(area)).is_equal(hard)
		assert_int(hard.size()).is_between(1, 1 if rooms == ORDER_D else 2)
		areas_with[hard.size()] += 1
	# One of the five orders has room for one only, half of the others get two.
	assert_float(areas_with[2] / 10000.0).is_equal_approx(0.4, 0.03)
	assert_float(float(on_side[0]) / (on_side[0] + on_side[1])).is_equal_approx(0.5, 0.03)


func test_every_allowed_place_of_hard_doors_happens() -> void:
	var seen: Dictionary[String, bool] = {}
	for run_seed: int in 2000:
		var run: RunPlan = _run(run_seed)
		seen["%s %s" % [RUN_RULES.area_orders[_order_of(run.rooms(0))], _doors(run).hard_rooms(0)]] = true
	assert_array(seen.keys()).contains_exactly_in_any_order([
		"NNRENNRB [1]", "NNRENNRB [5]", "NNRENNRB [1, 5]",
		"NNRNENRB [1]", "NNRNENRB [3]", "NNRNENRB [1, 3]",
		"NNRNNERB [1]", "NNRNNERB [3]", "NNRNNERB [4]", "NNRNNERB [1, 3]", "NNRNNERB [1, 4]",
		"NNNRENRB [1]", "NNNRENRB [2]",
		"NNNRNERB [1]", "NNNRNERB [2]", "NNNRNERB [4]", "NNNRNERB [1, 4]", "NNNRNERB [2, 4]",
	])


func test_rooms_without_a_choice_have_one_door() -> void:
	for run_seed: int in 100:
		var run: RunPlan = _run(run_seed)
		var rooms: Array[RunRules.Room] = run.rooms(1)
		var first: Array[DoorOffer] = _doors(run).offers(1, 0)
		assert_int(first.size()).is_equal(1)
		assert_int(first[0].item).is_not_equal(DoorOffer.Item.NONE)
		assert_array(PLANTS).contains([first[0].plant])
		for room: int in rooms.size():
			if rooms[room] in [REST, BOSS]:
				var doors: Array[DoorOffer] = _doors(run).offers(1, room)
				assert_int(doors.size()).is_equal(1)
				assert_int(doors[0].room).is_equal(rooms[room])
				assert_int(doors[0].item).is_equal(DoorOffer.Item.NONE)
				assert_str(doors[0].plant).is_empty()


func test_elite_doors_show_two_different_elites() -> void:
	var seen: Dictionary[Array, bool] = {}
	for run_seed: int in 500:
		var run: RunPlan = _run(run_seed)
		var doors: Array[DoorOffer] = _doors(run).offers(2, run.rooms(2).find(ELITE), ELITES)
		assert_int(doors.size()).is_equal(2)
		assert_int(doors[0].room).is_equal(ELITE)
		seen[[doors[0].elite, doors[1].elite]] = true
	assert_int(seen.size()).is_equal(6)
	for pair: Array in seen:
		assert_str(pair[0]).is_not_equal(pair[1])


func test_a_single_elite_has_one_door() -> void:
	var run: RunPlan = _run(5)
	var doors: Array[DoorOffer] = _doors(run).offers(0, run.rooms(0).find(ELITE), [&"only"])
	assert_int(doors.size()).is_equal(1)
	assert_str(doors[0].elite).is_equal("only")


func test_offers_do_not_depend_on_earlier_questions() -> void:
	for run_seed: int in 50:
		var asked_all: DoorPlan = _doors(_run(run_seed))
		var all: Array[String] = []
		for room: int in 8:
			all.append(_text(asked_all.offers(1, room, ELITES)))
		for room: int in [6, 4, 1, 5, 2, 3]:
			assert_str(_text(_doors(_run(run_seed)).offers(1, room, ELITES))).is_equal(all[room])


func test_rooms_and_areas_have_their_own_offers() -> void:
	var neighbours: Dictionary[String, bool] = {}
	var areas: Dictionary[String, bool] = {}
	var hard: Dictionary[String, bool] = {}
	var elites: Dictionary[String, bool] = {}
	for run_seed: int in 2000:
		var run: RunPlan = _run(run_seed)
		var plan: DoorPlan = _doors(run)
		# Rooms 0 and 1 are normal in every order.
		var here: String = _item_and_plant(plan.offers(0, 0)[0])
		neighbours[here + _item_and_plant(plan.offers(0, 1)[0])] = true
		areas[here + _item_and_plant(plan.offers(1, 0)[0])] = true
		if run.rooms(0) == run.rooms(1):
			hard["%s %s" % [plan.hard_rooms(0), plan.hard_rooms(1)]] = true
			var elite_room: int = run.rooms(0).find(ELITE)
			elites[plan.offers(0, elite_room, ELITES)[0].elite + plan.offers(1, elite_room, ELITES)[0].elite] = true
	# Two items and four plants: 8 offers, so 64 combinations.
	assert_int(neighbours.size()).is_equal(64)
	assert_int(areas.size()).is_equal(64)
	assert_int(elites.size()).is_equal(9)
	assert_array(hard.keys()).contains(["[1] [3]", "[3] [1]", "[1] [2]", "[2] [1]"])


func test_the_hard_mark_says_nothing_about_the_item() -> void:
	var hard: int = 0
	var armor: int = 0
	for run_seed: int in 8000:
		var run: RunPlan = _run(run_seed)
		var plan: DoorPlan = _doors(run)
		for room: int in plan.hard_rooms(0):
			for door: DoorOffer in plan.offers(0, room):
				if door.hard:
					hard += 1
					armor += 1 if door.item == DoorOffer.Item.ARMOR else 0
	assert_float(float(armor) / hard).is_equal_approx(0.7, 0.02)


func test_an_equal_door_can_change_to_any_other_plant() -> void:
	var changes: Dictionary[String, bool] = {}
	for run_seed: int in 3000:
		var run: RunPlan = _run(run_seed)
		var random: RandomNumberGenerator = run.room_random(0, 1, 1, &"offer")
		var armor: bool = random.randf() < RULES.armor_share
		var plant: StringName = PLANTS[random.randi_range(0, 3)]
		var doors: Array[DoorOffer] = _doors(run).offers(0, 1)
		if armor == (doors[0].item == DoorOffer.Item.ARMOR) and plant == doors[0].plant:
			changes["%s %s" % [plant, doors[1].plant]] = true
	assert_int(changes.size()).is_equal(12)


func _run(run_seed: int) -> RunPlan:
	return RunPlan.new(RUN_RULES, run_seed)


func _doors(run: RunPlan) -> DoorPlan:
	return DoorPlan.new(RULES, run)


func _rooms_with_choice(rooms: Array[RunRules.Room]) -> Array:
	return range(1, rooms.size()).filter(func(room: int) -> bool: return rooms[room] == NORMAL)


func _order_of(rooms: Array[RunRules.Room]) -> int:
	return range(RUN_RULES.area_orders.size()).filter(
		func(order: int) -> bool: return RUN_RULES.rooms(order) == rooms)[0]


func _text(doors: Array[DoorOffer]) -> String:
	var text: String = ""
	for door: DoorOffer in doors:
		text += "%d %d %s %s %s;" % [door.room, door.item, door.plant, door.hard, door.elite]
	return text


func _item_and_plant(door: DoorOffer) -> String:
	return "%d%s " % [door.item, door.plant]

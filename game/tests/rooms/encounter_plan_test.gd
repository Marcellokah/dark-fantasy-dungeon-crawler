extends GdUnitTestSuite
## Criteria 7 and 8 of docs/specs/008-room-generation.md, and its table of points. Uses dummy enemies.

const RUN_RULES: RunRules = preload("res://src/run/run_rules.tres")
const RULES: EncounterRules = preload("res://src/rooms/encounter_rules.tres")
## Points in the order opening, middle, peak, hard middle, hard peak, beside the elite.
const ALONE: Array[Array] = [[3, 4, 5, 6, 8, 3], [5, 7, 9, 11, 13, 5], [8, 10, 13, 15, 18, 8]]
const TOGETHER: Array[Array] = [[5, 6, 8, 9, 12, 5], [8, 11, 14, 17, 20, 8], [12, 15, 20, 23, 24, 12]]


func test_points_of_a_room_before_a_rest_in_the_second_area() -> void:
	var run: RunPlan = _run_with(1, "NNRENNRB")
	var plan: EncounterPlan = EncounterPlan.new(RULES, run)
	assert_int(plan.encounter(1, 1, 0, false, 1, _pool()).points()).is_equal(9)
	assert_int(plan.encounter(1, 1, 0, true, 1, _pool()).points()).is_equal(13)
	assert_int(plan.encounter(1, 1, 0, false, 2, _pool()).points()).is_equal(14)
	assert_int(plan.encounter(1, 1, 0, true, 2, _pool()).points()).is_equal(20)


func test_every_room_spends_its_points_by_the_rules() -> void:
	var seen: Dictionary[String, bool] = {}
	for run_seed: int in 300:
		var run: RunPlan = RunPlan.new(RUN_RULES, run_seed)
		var plan: EncounterPlan = EncounterPlan.new(RULES, run)
		for area: int in RunRules.AREAS:
			var rooms: Array[RunRules.Room] = run.rooms(area)
			for room: int in rooms.size():
				if rooms[room] not in [RunRules.Room.NORMAL, RunRules.Room.ELITE]:
					continue
				for hard: bool in [false, true]:
					var column: int = _column(rooms, room, hard)
					if column < 0:
						continue
					for players: int in [1, 2]:
						var result: Encounter = plan.encounter(area, room, 0, hard, players, _pool())
						var expected: int = (ALONE if players == 1 else TOGETHER)[area][column]
						assert_int(result.points()).is_equal(expected)
						_check(result, area, column, players)
						seen["%d %d %d" % [area, column, players]] = true
	assert_int(seen.size()).is_equal(36)


func test_rewards_are_shared_equally() -> void:
	assert_array(EncounterPlan.split(50, 3)).is_equal([17, 17, 16])
	assert_array(EncounterPlan.split(50, 6)).is_equal([9, 9, 8, 8, 8, 8])
	assert_array(EncounterPlan.split(30, 4)).is_equal([8, 8, 7, 7])


func test_a_smaller_pool_is_enough_where_the_rules_allow_it() -> void:
	var pool: Array[EnemyKind] = [_kind(&"one", 1), _kind(&"two", 2)]
	var plan: EncounterPlan = EncounterPlan.new(RULES, _run_with(0, "NNRENNRB"))
	for players: int in [1, 2]:
		for room: int in [0, 1, 3, 4, 5]:
			assert_object(plan.encounter(0, room, 0, false, players, pool)).is_not_null()


func test_points_that_cannot_be_spent_give_nothing() -> void:
	var plan: EncounterPlan = EncounterPlan.new(RULES, _run_with(0, "NNRENNRB"))
	var pool: Array[EnemyKind] = [_kind(&"two", 2)]
	await assert_error(func() -> void: assert_object(plan.encounter(0, 1, 0, false, 1, pool)).is_null()) \
		.is_push_error("No enemies for 5 points in area 0")


func test_the_same_door_has_the_same_enemies() -> void:
	var different: int = 0
	for run_seed: int in 50:
		var first: EncounterPlan = EncounterPlan.new(RULES, RunPlan.new(RUN_RULES, run_seed))
		var second: EncounterPlan = EncounterPlan.new(RULES, RunPlan.new(RUN_RULES, run_seed))
		second.encounter(0, 0, 0, false, 1, _pool())
		var text: String = _text(first.encounter(2, 1, 0, false, 1, _pool()))
		assert_str(_text(second.encounter(2, 1, 0, false, 1, _pool()))).is_equal(text)
		if _text(first.encounter(2, 1, 1, false, 1, _pool())) != text:
			different += 1
	assert_int(different).is_greater(25)


func test_all_allowed_numbers_and_kinds_happen() -> void:
	var counts: Dictionary[int, bool] = {}
	var ids: Dictionary[StringName, bool] = {}
	var groups: Dictionary[int, int] = {1: 0, 2: 0, 3: 0}
	# The last group takes what is left, so its size varies even without luck. The first does not.
	var first_groups: Dictionary[int, int] = {1: 0, 2: 0, 3: 0}
	var opening: Dictionary[StringName, bool] = {}
	for run_seed: int in 300:
		var run: RunPlan = RunPlan.new(RUN_RULES, run_seed)
		var result: Encounter = EncounterPlan.new(RULES, run).encounter(1, 1, 0, false, 1, _pool())
		counts[result.enemies.size()] = true
		for kind: EnemyKind in result.enemies:
			ids[kind.id] = true
		for size: int in result.group_sizes:
			groups[size] += 1
		first_groups[result.group_sizes[0]] += 1
		opening[EncounterPlan.new(RULES, run).encounter(0, 0, 0, false, 1, _pool()).enemies[0].id] = true
	assert_array(counts.keys()).contains_exactly_in_any_order([3, 4, 5, 6])
	assert_array(ids.keys()).contains_exactly_in_any_order([&"one", &"other_one", &"two", &"three"])
	assert_array(opening.keys()).contains_exactly_in_any_order([&"one", &"other_one"])
	for size: int in groups:
		assert_int(groups[size]).override_failure_message("groups of %d" % size).is_greater(50)
		assert_int(first_groups[size]).override_failure_message("first groups of %d" % size).is_greater(50)


func _check(result: Encounter, area: int, column: int, players: int) -> void:
	var size: int = result.enemies.size()
	if column == 5:
		assert_int(size).is_equal(3 if players == 1 else 4)
	else:
		assert_int(size).is_between(3 if players == 1 else 4, 6 if players == 1 else 8)
	assert_int(result.rewards.size()).is_equal(size)
	assert_array(result.rewards).is_equal(EncounterPlan.split(30 if column == 5 else 50, size))
	assert_int(_sum(result.group_sizes)).is_equal(size)
	assert_int(result.group_sizes.size()).is_less_equal(3 if column == 5 else 4)
	# More do not fit into every floor plan. The elite counts as one.
	assert_int(result.group_sizes.size()).is_less_equal(2 if column == 5 else 3)
	for group: int in result.group_sizes:
		assert_int(group).is_between(1, 3)
	for kind: EnemyKind in result.enemies:
		if area == 0:
			assert_int(kind.points).is_less(3)
		if column == 0:
			assert_object(kind).is_same(result.enemies[0])
	if column == 0:
		assert_int(result.group_sizes[0]).is_equal(1)


## Column of the table, or -1 where no hard door can be.
func _column(rooms: Array[RunRules.Room], room: int, hard: bool) -> int:
	if rooms[room] == RunRules.Room.ELITE:
		return -1 if hard else 5
	if room == 0:
		return -1 if hard else 0
	if rooms[room + 1] == RunRules.Room.REST:
		return 4 if hard else 2
	return 3 if hard else 1


func _run_with(area: int, order: String) -> RunPlan:
	var wanted: Array[RunRules.Room] = RUN_RULES.rooms(RUN_RULES.area_orders.find(order))
	var run_seed: int = 0
	while RunPlan.new(RUN_RULES, run_seed).rooms(area) != wanted:
		run_seed += 1
	return RunPlan.new(RUN_RULES, run_seed)


func _pool() -> Array[EnemyKind]:
	return [_kind(&"one", 1), _kind(&"other_one", 1), _kind(&"two", 2), _kind(&"three", 3)]


func _kind(id: StringName, points: int) -> EnemyKind:
	var kind: EnemyKind = EnemyKind.new()
	kind.id = id
	kind.points = points
	return kind


func _sum(numbers: Array[int]) -> int:
	return numbers.reduce(func(total: int, number: int) -> int: return total + number, 0)


func _text(result: Encounter) -> String:
	return "%s %s" % [result.enemies.map(func(kind: EnemyKind) -> StringName: return kind.id), result.group_sizes]


func test_rooms_and_areas_have_their_own_enemies() -> void:
	# With equal budgets, equal luck would always give equal numbers of enemies.
	var rules: EncounterRules = RULES.duplicate()
	rules.middle = [9, 9, 9]
	rules.peak = [9, 9, 9]
	rules.max_kind_points = [3, 3, 3]
	var rooms: Dictionary[Vector2i, bool] = {}
	var areas: Dictionary[Vector2i, bool] = {}
	for run_seed: int in 500:
		var run: RunPlan = RunPlan.new(RUN_RULES, run_seed)
		var plan: EncounterPlan = EncounterPlan.new(rules, run)
		var here: int = plan.encounter(0, 1, 0, false, 1, _pool()).enemies.size()
		areas[Vector2i(here, plan.encounter(1, 1, 0, false, 1, _pool()).enemies.size())] = true
		if run.rooms(0)[2] == RunRules.Room.NORMAL:
			rooms[Vector2i(here, plan.encounter(0, 2, 0, false, 1, _pool()).enemies.size())] = true
	assert_int(areas.size()).is_equal(16)
	assert_int(rooms.size()).is_equal(16)

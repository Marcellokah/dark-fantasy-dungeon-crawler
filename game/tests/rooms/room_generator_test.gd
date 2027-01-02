extends GdUnitTestSuite
## Criteria 9 and 10 of docs/specs/008-room-generation.md.

const RUN_RULES: RunRules = preload("res://src/run/run_rules.tres")
const ENCOUNTER_RULES: EncounterRules = preload("res://src/rooms/encounter_rules.tres")
const LAYOUT_RULES: LayoutRules = preload("res://src/rooms/layout_rules.tres")
const RULES: PlacementRules = preload("res://src/rooms/placement_rules.tres")
const ROOMS: int = 10000
const FIGHTS_PER_RUN: int = 15


func test_ten_thousand_rooms() -> void:
	# The specification allows 20 failed attempts before the fallback.
	assert_int(RULES.layouts).is_equal(20)
	@warning_ignore("integer_division")
	var runs: int = ROOMS / FIGHTS_PER_RUN + 1
	var mutex: Mutex = Mutex.new()
	var made: Array[Vector2i] = []
	var fallbacks: Array[Vector2i] = []
	var broken: Array[String] = []
	# Every run has its own plan, so the runs can be made at the same time.
	var task: int = WorkerThreadPool.add_group_task(func(run_seed: int) -> void:
		var run: RunPlan = RunPlan.new(RUN_RULES, run_seed)
		var generator: RoomGenerator = _generator(run)
		for spot: Vector2i in _fights(run):
			var room: GeneratedRoom = _generate(generator, run, spot, run_seed)
			var problems: Array[String] = generator.problems(room)
			# Beside a slope a block would change where one can walk up.
			for block: Rect2i in room.layout.blocks:
				if not room.layout.is_level(block.grow(1)):
					problems.append("the object at %s touches a slope" % block.position)
			mutex.lock()
			made.append(Vector2i(spot.x, room.layout.shape))
			if room.is_fallback:
				fallbacks.append(made[-1])
			broken.append_array(problems)
			mutex.unlock(), runs)
	WorkerThreadPool.wait_for_group_task_completion(task)
	assert_int(made.size()).is_equal(runs * FIGHTS_PER_RUN)
	assert_array(broken).is_empty()
	assert_int(fallbacks.size() * 100).is_less_equal(made.size())
	var seen: Dictionary[Vector2i, bool] = {}
	for area_and_shape: Vector2i in made:
		seen[area_and_shape] = true
	# Three shapes in the first area, five in the second, six in the third.
	assert_int(seen.size()).is_equal(14)


## Measures the rules again, without the code of the game.
func test_the_rules_measured_from_outside() -> void:
	for run_seed: int in 8:
		var run: RunPlan = RunPlan.new(RUN_RULES, run_seed)
		var generator: RoomGenerator = _generator(run)
		for spot: Vector2i in _fights(run):
			_measure(_generate(generator, run, spot, run_seed), run.rooms(spot.x)[spot.y], spot.y)


func test_the_fallback_keeps_the_rules() -> void:
	var rules: PlacementRules = RULES.duplicate()
	rules.layouts = 0
	for run_seed: int in 8:
		var run: RunPlan = RunPlan.new(RUN_RULES, run_seed)
		var generator: RoomGenerator = RoomGenerator.new(run, ENCOUNTER_RULES, LAYOUT_RULES, rules)
		for spot: Vector2i in _fights(run):
			var room: GeneratedRoom = _generate(generator, run, spot, run_seed)
			assert_bool(room.is_fallback).is_true()
			assert_array(generator.problems(room)).is_empty()
			_measure(room, run.rooms(spot.x)[spot.y], spot.y)


func test_a_room_that_breaks_a_rule_is_thrown_away() -> void:
	# Stricter than the sizes the builder draws, so some floor plans are too wide.
	var strict: LayoutRules = LAYOUT_RULES.duplicate()
	strict.largest_room = Vector2i(26, 40)
	var failures: int = 0
	for run_seed: int in 30:
		var run: RunPlan = RunPlan.new(RUN_RULES, run_seed)
		var generator: RoomGenerator = RoomGenerator.new(run, ENCOUNTER_RULES, strict, RULES)
		var room: GeneratedRoom = generator.generate(0, 1, 0, false, 1, _pool())
		failures += room.failures
		assert_int(room.layout.size.x).is_less_equal(26)
		assert_bool(room.is_fallback).is_false()
	assert_int(failures).is_greater(10)


func test_the_same_door_has_the_same_room() -> void:
	var different: int = 0
	for run_seed: int in 20:
		var run: RunPlan = RunPlan.new(RUN_RULES, run_seed)
		var fresh: RoomGenerator = _generator(run)
		var used: RoomGenerator = _generator(run)
		used.generate(0, 0, 0, false, 1, _pool())
		var text: String = _text(fresh.generate(1, 1, 0, false, 1, _pool()))
		assert_str(_text(used.generate(1, 1, 0, false, 1, _pool()))).is_equal(text)
		different += 1 if _text(fresh.generate(1, 1, 1, false, 1, _pool())) != text else 0
	assert_int(different).is_equal(20)


func test_cover_is_sometimes_there() -> void:
	var amounts: Dictionary[int, bool] = {}
	for run_seed: int in 40:
		var run: RunPlan = RunPlan.new(RUN_RULES, run_seed)
		# The first block is the landmark.
		amounts[_generator(run).generate(0, 1, 0, false, 1, _pool()).layout.blocks.size() - 1] = true
	assert_array(amounts.keys()).contains([0, 1, 2, 3])
	assert_int(amounts.size()).is_equal(4)


func test_no_room_without_enemies() -> void:
	var generator: RoomGenerator = _generator(RunPlan.new(RUN_RULES, 1))
	var nobody: Array[EnemyKind] = []
	await assert_error(func() -> void: assert_object(generator.generate(0, 0, 0, false, 1, nobody)).is_null()) \
		.is_push_error("No enemies for 3 points in area 0")


func test_the_check_names_the_broken_rule() -> void:
	assert_array(_problems_after(func(_room: GeneratedRoom) -> void: pass)).is_empty()
	assert_array(_problems_after(func(room: GeneratedRoom) -> void:
		room.placement.groups[1] = PackedVector2Array([Vector2(22.5, 8.5)])
	)).contains_exactly(["group 1 is too close to the entrance"])
	assert_array(_problems_after(func(room: GeneratedRoom) -> void:
		room.placement.groups[1] = PackedVector2Array([Vector2(14.5, 17.5)])
	)).contains_exactly(["groups 0 and 1 are too close"])
	assert_array(_problems_after(func(room: GeneratedRoom) -> void:
		room.placement.groups[1] = PackedVector2Array([Vector2(28.5, 17.5)])
	)).contains_exactly(["an enemy of group 1 stands in a wall"])
	assert_array(_problems_after(func(room: GeneratedRoom) -> void:
		room.placement.centers[1] = Vector2(25.5, 19.5)
	)).contains_exactly(["group 1 has no free space"])
	# A slope of one level is fine, a ledge is not.
	assert_array(_problems_after(func(room: GeneratedRoom) -> void:
		room.layout.carve(Rect2i(24, 0, 4, 40), 1)
	)).is_empty()
	assert_array(_problems_after(func(room: GeneratedRoom) -> void:
		room.layout.carve(Rect2i(24, 0, 4, 40), 2)
	)).contains_exactly(["group 1 has no free space"])
	assert_array(_problems_after(func(room: GeneratedRoom) -> void:
		room.layout.blocks.clear()
	)).contains_exactly(["there is no landmark"])
	assert_array(_problems_after(func(room: GeneratedRoom) -> void:
		room.placement.plants = [Vector2i(0, 20), room.placement.item]
	)).contains_exactly(["a plant grows where the item appears"])
	assert_array(_problems_after(func(room: GeneratedRoom) -> void:
		room.placement.item = Vector2i(-1, 3)
	)).contains_exactly(["the spot at (-1, 3) is in a wall"])
	assert_array(_problems_after(func(room: GeneratedRoom) -> void:
		room.layout.wall_up(Rect2i(8, 4, 12, 1))
	)).contains(["the landmark cannot be seen from the entrance"])
	assert_array(_problems_after(func(room: GeneratedRoom) -> void:
		room.layout.carve(Rect2i(13, 10, 1, 2), 1)
	)).contains_exactly(["the object at (13, 10) stands on a slope"])


func test_cover_on_either_diagonal_hides_the_landmark() -> void:
	var block: Rect2 = Rect2(4, 4, 2, 2)
	# Each line cuts one corner, so it crosses only one of the diagonals.
	for line: PackedVector2Array in [PackedVector2Array([Vector2(3, 5), Vector2(5, 3)]), PackedVector2Array([Vector2(5, 3), Vector2(7, 5)]),
			PackedVector2Array([Vector2(3, 5), Vector2(5, 7)]), PackedVector2Array([Vector2(5, 7), Vector2(7, 5)])]:
		var inward: Vector2 = (block.get_center() - (line[0] + line[1]) * 0.5) * 0.2
		assert_bool(RoomFurnisher.hides(block, line[0] + inward, line[1] + inward)).is_true()
	assert_bool(RoomFurnisher.hides(block, Vector2(0, 0), Vector2(3, 9))).is_false()


## The simple room with a lone enemy and a pair, changed by hand.
func _problems_after(change: Callable) -> Array[String]:
	var layout: RoomLayout = LayoutBuilder.plain(RoomLayout.Shape.HALL, Vector2i(28, 40))
	var placement: RoomPlacement = RoomPlacement.new()
	placement.centers = [Vector2(5.5, 17.5), Vector2(22.5, 19.5)]
	placement.groups = [PackedVector2Array([Vector2(5.5, 17.5)]), PackedVector2Array([Vector2(21.5, 19.5), Vector2(23.5, 19.5)])]
	placement.item = Vector2i(14, 20)
	layout.block(Rect2i(13, 10, 2, 2))
	var room: GeneratedRoom = GeneratedRoom.new()
	room.layout = layout
	room.placement = placement
	change.call(room)
	return PlacementCheck.problems(layout, placement, RULES)


func _measure(room: GeneratedRoom, kind: RunRules.Room, number: int) -> void:
	var layout: RoomLayout = room.layout
	var placement: RoomPlacement = room.placement
	assert_int(layout.size.x).is_between(14, 28)
	assert_int(layout.size.y).is_between(24, 40)
	assert_bool(_reaches_everything(layout)).is_true()
	var entrance: Vector2 = Vector2(layout.entrance.cell) + Vector2(0.5, 0.5)
	var groups: Array[PackedVector2Array] = placement.groups.duplicate()
	var sizes: Array[int] = []
	for group: PackedVector2Array in groups:
		sizes.append(group.size())
	assert_array(sizes).is_equal(room.encounter.group_sizes)
	assert_bool(placement.has_elite).is_equal(kind == RunRules.Room.ELITE)
	if placement.has_elite:
		groups.append(PackedVector2Array([placement.elite()]))
	assert_int(placement.centers.size()).is_equal(groups.size())
	for i: int in groups.size():
		for enemy: Vector2 in groups[i]:
			assert_float(enemy.distance_to(entrance)).is_greater_equal(14.0)
			assert_float(enemy.distance_to(placement.centers[i])).is_less(1.5)
			for other: int in i:
				for neighbour: Vector2 in groups[other]:
					assert_bool(enemy.distance_to(neighbour) >= 10.0 or _wall_between(layout, enemy, neighbour)).is_true()
		assert_bool(_is_open(layout, placement.centers[i])).is_true()
		if number == 0 and i > 0:
			assert_float(placement.centers[i].distance_to(entrance)) \
				.is_greater(placement.centers[0].distance_to(entrance))
		if placement.has_elite and i < groups.size() - 1:
			assert_float(placement.elite().distance_to(entrance)) \
				.is_greater(placement.centers[i].distance_to(entrance))
	var landmark: Rect2i = layout.blocks[0]
	assert_vector(landmark.size).is_equal(Vector2i(2, 2))
	assert_float(Vector2(landmark.get_center()).distance_to(entrance)).is_greater_equal(8.0)
	assert_int(placement.plants.size()).is_equal(6)
	assert_bool(layout.has_floor(placement.item)).is_true()
	for block: Rect2i in layout.blocks:
		for x: int in range(block.position.x, block.end.x):
			for y: int in range(block.position.y, block.end.y):
				assert_int(layout.level(Vector2i(x, y))).is_equal(layout.level(block.position))
	for plant: Vector2i in placement.plants:
		assert_bool(layout.has_floor(plant)).is_true()
		assert_float(plant.distance_to(placement.item)).is_greater_equal(3.0)
		assert_bool(_touches_a_wall(layout, plant)).is_true()


## Pushes a square of four metres through the room, step by step, and looks at what it has covered.
func _reaches_everything(layout: RoomLayout) -> bool:
	var covered: Dictionary[Vector2i, bool] = {}
	var seen: Dictionary[Vector2i, bool] = {}
	var waiting: Array[Vector2i] = []
	for x: int in range(-3, 1):
		for y: int in range(-3, 1):
			waiting.append(layout.entrance.cell + Vector2i(x, y))
	while not waiting.is_empty():
		var at: Vector2i = waiting.pop_back()
		if seen.has(at):
			continue
		seen[at] = true
		if not _square_fits(layout, at):
			continue
		for x: int in 4:
			for y: int in 4:
				covered[at + Vector2i(x, y)] = true
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			waiting.append(at + step)
	for y: int in layout.size.y:
		for x: int in layout.size.x:
			if layout.has_floor(Vector2i(x, y)) and not covered.has(Vector2i(x, y)):
				return false
	return layout.doorways().all(func(door: RoomLayout.Doorway) -> bool: return covered.has(door.cell))


func _square_fits(layout: RoomLayout, at: Vector2i) -> bool:
	for x: int in 4:
		for y: int in 4:
			var cell: Vector2i = at + Vector2i(x, y)
			if not layout.has_floor(cell):
				return false
			if x > 0 and absi(layout.level(cell) - layout.level(cell + Vector2i.LEFT)) > 1:
				return false
			if y > 0 and absi(layout.level(cell) - layout.level(cell + Vector2i.UP)) > 1:
				return false
	return true


func _touches_a_wall(layout: RoomLayout, cell: Vector2i) -> bool:
	for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var next: Vector2i = cell + step
		if not layout.has_floor(next) and not layout.blocks.any(func(area: Rect2i) -> bool: return area.has_point(next)):
			return true
	return false


## No wall, object or ledge within four metres.
func _is_open(layout: RoomLayout, middle: Vector2) -> bool:
	for angle: int in 48:
		var last: Vector2i = Vector2i(middle.floor())
		for step: int in range(1, 40):
			var cell: Vector2i = Vector2i((middle + Vector2.from_angle(TAU * angle / 48.0) * step * 0.1).floor())
			if not layout.has_floor(cell) or absi(layout.level(cell) - layout.level(last)) > 1:
				return false
			last = cell
	return true


func _wall_between(layout: RoomLayout, from: Vector2, to: Vector2) -> bool:
	for step: int in 201:
		if not layout.has_floor(Vector2i(from.lerp(to, step / 200.0).floor())):
			return true
	return false


func _generator(run: RunPlan) -> RoomGenerator:
	return RoomGenerator.new(run, ENCOUNTER_RULES, LAYOUT_RULES, RULES)


## One and two players, both doors, and hard doors where one could be.
func _generate(generator: RoomGenerator, run: RunPlan, spot: Vector2i, run_seed: int) -> GeneratedRoom:
	var hard: bool = run_seed % 3 == 0 and spot.y > 0 and run.rooms(spot.x)[spot.y] == RunRules.Room.NORMAL
	return generator.generate(spot.x, spot.y, (run_seed >> 1) % 2, hard, 1 + run_seed % 2, _pool())


## Area and number of each normal and elite room.
func _fights(run: RunPlan) -> Array[Vector2i]:
	var fights: Array[Vector2i] = []
	for area: int in RunRules.AREAS:
		var rooms: Array[RunRules.Room] = run.rooms(area)
		for room: int in rooms.size():
			if rooms[room] in [RunRules.Room.NORMAL, RunRules.Room.ELITE]:
				fights.append(Vector2i(area, room))
	return fights


func _pool() -> Array[EnemyKind]:
	var pool: Array[EnemyKind] = []
	for points: int in [1, 2, 3]:
		var kind: EnemyKind = EnemyKind.new()
		kind.points = points
		pool.append(kind)
	return pool


func _text(room: GeneratedRoom) -> String:
	return "%s %s %s %s %s" % [
		room.layout.size, room.layout.blocks, room.placement.groups, room.placement.plants, room.placement.item]

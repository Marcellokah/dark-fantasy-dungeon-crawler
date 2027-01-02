extends GdUnitTestSuite
## Criterion 11 of docs/specs/008-room-generation.md, and the rules of the six floor plans.

const RUN_RULES: RunRules = preload("res://src/run/run_rules.tres")
const RULES: LayoutRules = preload("res://src/rooms/layout_rules.tres")
const HALL: RoomLayout.Shape = RoomLayout.Shape.HALL
const BROKEN: RoomLayout.Shape = RoomLayout.Shape.BROKEN
const CORNER: RoomLayout.Shape = RoomLayout.Shape.CORNER
const CROSS: RoomLayout.Shape = RoomLayout.Shape.CROSS
const GALLERY: RoomLayout.Shape = RoomLayout.Shape.GALLERY
const PIT: RoomLayout.Shape = RoomLayout.Shape.PIT


func test_shapes_of_a_thousand_runs() -> void:
	var seen: Array[Dictionary] = [{}, {}, {}]
	for run_seed: int in 1000:
		var run: RunPlan = RunPlan.new(RUN_RULES, run_seed)
		var plan: LayoutPlan = LayoutPlan.new(RULES, run)
		var last: int = -1
		for area: int in RunRules.AREAS:
			var used: Array[int] = []
			for room: int in _fights(run, area):
				var shape: RoomLayout.Shape = plan.shape(area, room)
				assert_int(shape).is_not_equal(last)
				last = shape
				used.append(shape)
				seen[area][shape] = true
			assert_int(used.size()).is_equal(5)
			for shape: int in used:
				assert_int(used.count(shape)).is_less_equal(2)
	assert_array(seen[0].keys()).contains_exactly_in_any_order([HALL, BROKEN, CORNER])
	assert_array(seen[1].keys()).contains_exactly_in_any_order([HALL, BROKEN, CORNER, CROSS, GALLERY])
	assert_array(seen[2].keys()).contains_exactly_in_any_order([HALL, BROKEN, CORNER, CROSS, GALLERY, PIT])


func test_every_shape_keeps_the_rules(
		shape: RoomLayout.Shape, test_parameters: Array = [[HALL], [BROKEN], [CORNER], [CROSS], [GALLERY], [PIT]]) -> void:
	for i: int in 60:
		var layout: RoomLayout = _build(shape, i)
		assert_int(layout.size.x).is_between(14, 28)
		assert_int(layout.size.y).is_between(24, 40)
		assert_int(layout.exits.size()).is_equal(2)
		assert_array(LayoutCheck.problems(layout, RULES)).is_empty()
		assert_bool(_walk(layout)).is_true()


func test_both_sides_and_all_sizes_happen() -> void:
	var entrances: Dictionary[bool, bool] = {}
	var widths: Dictionary[int, bool] = {}
	for i: int in 100:
		var layout: RoomLayout = _build(CORNER, i)
		entrances[layout.entrance.cell.x * 2 < layout.size.x] = true
		widths[layout.size.x] = true
	assert_int(entrances.size()).is_equal(2)
	assert_array(widths.keys()).contains_exactly_in_any_order([26, 27, 28])


func test_mirroring_swaps_everything() -> void:
	var layout: RoomLayout = RoomLayout.new(HALL, Vector2i(5, 1))
	layout.carve(Rect2i(0, 0, 1, 1), 3)
	layout.carve(Rect2i(1, 0, 1, 1), 2)
	layout.carve(Rect2i(4, 0, 1, 1), 1)
	layout.entrance = RoomLayout.Doorway.new(Vector2i(0, 0), Vector2i.LEFT)
	layout.side_exit = RoomLayout.Doorway.new(Vector2i(1, 0), Vector2i.UP)
	layout.mirror()
	assert_str(_text(layout)).is_equal("(5, 1) (4, 0)1##23")
	assert_vector(layout.entrance.direction).is_equal(Vector2i.RIGHT)
	assert_vector(layout.side_exit.cell).is_equal(Vector2i(3, 0))


func test_the_far_half_of_the_corner_room_is_hidden() -> void:
	for i: int in 50:
		var layout: RoomLayout = _build(CORNER, i)
		for exit: RoomLayout.Doorway in layout.exits:
			assert_bool(_sees(layout, layout.entrance.cell, exit.cell)).is_false()


func test_gallery_and_pit_have_heights() -> void:
	for i: int in 50:
		var gallery: RoomLayout = _build(GALLERY, i)
		assert_int(gallery.level(gallery.entrance.cell)).is_equal(4)
		assert_int(gallery.level(gallery.size / 2)).is_equal(0)
		var pit: RoomLayout = _build(PIT, i)
		assert_int(pit.level(pit.entrance.cell)).is_equal(0)
		assert_int(pit.level(pit.size / 2)).is_equal(-4)


func test_the_same_door_has_the_same_layout() -> void:
	var different: Dictionary[String, int] = {"door": 0, "attempt": 0, "area": 0}
	for run_seed: int in 50:
		var first: LayoutPlan = LayoutPlan.new(RULES, RunPlan.new(RUN_RULES, run_seed))
		var second: LayoutPlan = LayoutPlan.new(RULES, RunPlan.new(RUN_RULES, run_seed))
		second.layout(2, 0, 0)
		var text: String = _text(first.layout(1, 1, 0))
		assert_str(_text(second.layout(1, 1, 0))).is_equal(text)
		assert_str(_text(second.layout(1, 1, 0, 3))).is_equal(_text(first.layout(1, 1, 0, 3)))
		different["door"] += 1 if _text(first.layout(1, 1, 1)) != text else 0
		different["attempt"] += 1 if _text(first.layout(1, 1, 0, 1)) != text else 0
		different["area"] += 1 if _text(first.layout(2, 1, 0)) != text else 0
	for what: String in different:
		assert_int(different[what]).override_failure_message(what).is_greater(40)


func test_rooms_of_the_same_shape_differ() -> void:
	var pairs: int = 0
	var equal: int = 0
	for run_seed: int in 100:
		var run: RunPlan = RunPlan.new(RUN_RULES, run_seed)
		var plan: LayoutPlan = LayoutPlan.new(RULES, run)
		var fights: Array = _fights(run, 0)
		for first: int in fights:
			for second: int in fights:
				if second > first and plan.shape(0, first) == plan.shape(0, second):
					pairs += 1
					equal += 1 if _text(plan.layout(0, first, 0)) == _text(plan.layout(0, second, 0)) else 0
	assert_int(pairs).is_greater(100)
	assert_int(equal * 10).is_less(pairs)


func test_the_check_names_the_broken_rule() -> void:
	var small: RoomLayout = _plain(Vector2i(13, 30))
	assert_array(LayoutCheck.problems(small, RULES)).contains_exactly(["size (13, 30) is not allowed"])
	var narrow: RoomLayout = _plain(Vector2i(20, 30))
	narrow.wall_up(Rect2i(0, 15, 8, 1))
	narrow.wall_up(Rect2i(11, 15, 9, 1))
	assert_array(LayoutCheck.problems(narrow, RULES)).contains_exactly(["no passage of 4 metres leads to (8, 15)"])
	narrow.carve(Rect2i(8, 15, 4, 1))
	assert_array(LayoutCheck.problems(narrow, RULES)).is_empty()
	var ledge: RoomLayout = _plain(Vector2i(20, 30))
	ledge.carve(Rect2i(0, 15, 20, 15), 2)
	assert_array(LayoutCheck.problems(ledge, RULES)).contains_exactly(["no passage of 4 metres leads to (0, 15)"])
	var open_door: RoomLayout = _plain(Vector2i(20, 30))
	open_door.side_exit.cell.x = 10
	assert_array(LayoutCheck.problems(open_door, RULES)).contains_exactly(["the door at (10, 22) is not on a wall"])


func _build(shape: RoomLayout.Shape, number: int) -> RoomLayout:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = number
	return LayoutBuilder.build(shape, RULES, random)


func _plain(size: Vector2i) -> RoomLayout:
	var layout: RoomLayout = RoomLayout.new(HALL, size)
	layout.carve(Rect2i(Vector2i.ZERO, size))
	layout.entrance = RoomLayout.Doorway.new(Vector2i(6, 0), Vector2i.UP)
	layout.exits = [
		RoomLayout.Doorway.new(Vector2i(2, size.y - 1), Vector2i.DOWN),
		RoomLayout.Doorway.new(Vector2i(8, size.y - 1), Vector2i.DOWN),
	]
	layout.side_exit = RoomLayout.Doorway.new(Vector2i(size.x - 1, 22), Vector2i.RIGHT)
	return layout


## A check of its own: single steps from the entrance reach every floor cell and every door.
func _walk(layout: RoomLayout) -> bool:
	var seen: Dictionary[Vector2i, bool] = {layout.entrance.cell: true}
	var waiting: Array[Vector2i] = [layout.entrance.cell]
	while not waiting.is_empty():
		var cell: Vector2i = waiting.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not seen.has(cell + step) and layout.is_joined(cell, cell + step):
				seen[cell + step] = true
				waiting.append(cell + step)
	var floor_cells: int = 0
	for y: int in layout.size.y:
		for x: int in layout.size.x:
			floor_cells += 1 if layout.has_floor(Vector2i(x, y)) else 0
	return seen.size() == floor_cells and layout.doorways().all(
		func(door: RoomLayout.Doorway) -> bool: return seen.has(door.cell))


func _sees(layout: RoomLayout, from: Vector2i, to: Vector2i) -> bool:
	for i: int in 200:
		var point: Vector2 = (Vector2(from) + Vector2.ONE * 0.5).lerp(Vector2(to) + Vector2.ONE * 0.5, i / 200.0)
		if not layout.has_floor(Vector2i(point.floor())):
			return false
	return true


func _fights(run: RunPlan, area: int) -> Array:
	var rooms: Array[RunRules.Room] = run.rooms(area)
	return range(rooms.size()).filter(func(room: int) -> bool:
		return rooms[room] in [RunRules.Room.NORMAL, RunRules.Room.ELITE])


func _text(layout: RoomLayout) -> String:
	var text: String = "%s %s" % [layout.size, layout.entrance.cell]
	for y: int in layout.size.y:
		for x: int in layout.size.x:
			var cell: Vector2i = Vector2i(x, y)
			text += str(layout.level(cell)) if layout.has_floor(cell) else "#"
	return text

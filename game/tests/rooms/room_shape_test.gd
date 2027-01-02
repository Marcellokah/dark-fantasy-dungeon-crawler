extends GdUnitTestSuite
## The pieces a room is built from fit its floor plan exactly.

const RUN_RULES: RunRules = preload("res://src/run/run_rules.tres")
const ENCOUNTER_RULES: EncounterRules = preload("res://src/rooms/encounter_rules.tres")
const LAYOUT_RULES: LayoutRules = preload("res://src/rooms/layout_rules.tres")
const PLACEMENT_RULES: PlacementRules = preload("res://src/rooms/placement_rules.tres")


func test_pieces_cover_every_shape_exactly() -> void:
	var seen: Dictionary[int, bool] = {}
	for run_seed: int in 12:
		for room: GeneratedRoom in _rooms(run_seed):
			seen[room.layout.shape] = true
			_check_cover(room)
	assert_int(seen.size()).is_equal(6)


func test_every_room_has_niches_behind_its_walls() -> void:
	for run_seed: int in 12:
		for room: GeneratedRoom in _rooms(run_seed):
			var shape: RoomShape = _shape(room)
			assert_int(shape.niches.size()).is_between(2, 6)
			for niche: RoomShape.Niche in shape.niches:
				assert_int(niche.area.get_area()).is_equal(10)
				# The frame of a door needs the wall beside it.
				for door: RoomLayout.Doorway in room.layout.doorways():
					assert_bool(niche.area.grow(2).has_point(door.cell + door.direction)).is_false()
				var front: Vector2i = niche.area.get_center() - niche.outward * 2
				assert_bool(room.layout.has_floor(front)).is_true()
				for y: int in range(niche.area.position.y, niche.area.end.y):
					for x: int in range(niche.area.position.x, niche.area.end.x):
						assert_bool(room.layout.has_floor(Vector2i(x, y))).is_false()


func test_slopes_climb_exactly_one_level() -> void:
	var amount: int = 0
	for run_seed: int in 12:
		for room: GeneratedRoom in _rooms(run_seed):
			for slope: RoomShape.Slope in _shape(room).slopes:
				amount += 1
				for y: int in range(slope.area.position.y, slope.area.end.y):
					for x: int in range(slope.area.position.x, slope.area.end.x):
						assert_int(room.layout.level(Vector2i(x, y))).is_equal(slope.level)
						assert_int(room.layout.level(Vector2i(x, y) + slope.up)).is_equal(slope.level + 1)
	assert_int(amount).is_greater(50)


## Otherwise the sides of a ramp would be steep edges that one gets stuck on.
func test_ramps_of_a_gallery_do_not_climb_to_their_sides() -> void:
	var galleries: int = 0
	for run_seed: int in 30:
		for room: GeneratedRoom in _rooms(run_seed):
			if room.layout.shape != RoomLayout.Shape.GALLERY:
				continue
			galleries += 1
			# All ramps lead along the side walls or across, never both in one room.
			var ways: Dictionary[int, bool] = {}
			for slope: RoomShape.Slope in _shape(room).slopes:
				ways[absi(slope.up.x)] = true
			assert_int(ways.size()).is_equal(1)
			for ledge: RoomShape.Edge in _shape(room).ledges:
				for slope: RoomShape.Slope in _shape(room).slopes:
					assert_bool(ledge.area.intersects(slope.area)).is_false()
	assert_int(galleries).is_greater(3)


func test_merged_rectangles_cover_the_cells_once() -> void:
	var cells: Dictionary = {}
	for cell: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(5, 5)]:
		cells[cell] = true
	assert_array(RoomShape.merge(cells)).is_equal([Rect2i(0, 0, 2, 2), Rect2i(2, 1, 1, 1), Rect2i(5, 5, 1, 1)])


func _check_cover(room: GeneratedRoom) -> void:
	var layout: RoomLayout = room.layout
	var shape: RoomShape = _shape(room)
	var floors: Dictionary[Vector2i, int] = {}
	for slab: RoomShape.Slab in shape.slabs:
		for cell: Vector2i in _cells(slab.area):
			assert_bool(floors.has(cell)).is_false()
			floors[cell] = slab.level
	var walls: Dictionary[Vector2i, bool] = {}
	for area: Rect2i in shape.walls:
		for cell: Vector2i in _cells(area):
			assert_bool(walls.has(cell) or floors.has(cell)).is_false()
			walls[cell] = true
	for cell: Vector2i in _cells(Rect2i(Vector2i.ONE * -1, layout.size + Vector2i.ONE * 2)):
		if layout.has_floor(cell):
			assert_int(floors.get(cell, 99)).is_equal(layout.level(cell))
			for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				# No hole in the shell: every side leads to a floor or ends at a wall.
				var next: Vector2i = cell + side
				assert_bool(floors.has(next) or walls.has(next)).is_true()


func _cells(area: Rect2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			cells.append(Vector2i(x, y))
	return cells


func _shape(room: GeneratedRoom) -> RoomShape:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 3
	return RoomShape.new(room, 6, random)


func _rooms(run_seed: int) -> Array[GeneratedRoom]:
	var pool: Array[EnemyKind] = []
	for points: int in [1, 2, 3]:
		var kind: EnemyKind = EnemyKind.new()
		kind.points = points
		pool.append(kind)
	var run: RunPlan = RunPlan.new(RUN_RULES, run_seed)
	var generator: RoomGenerator = RoomGenerator.new(run, ENCOUNTER_RULES, LAYOUT_RULES, PLACEMENT_RULES)
	var rooms: Array[GeneratedRoom] = []
	for room: int in run.rooms(2).size():
		if run.rooms(2)[room] in [RunRules.Room.NORMAL, RunRules.Room.ELITE]:
			rooms.append(generator.generate(2, room, 0, false, 1, pool))
	return rooms

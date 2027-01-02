extends GdUnitTestSuite
## A generated room can be built in every zone and walked through from the entrance to every door.

const SCENE: PackedScene = preload("res://scenes/rooms/room.tscn")
const RUN_RULES: RunRules = preload("res://src/run/run_rules.tres")
const ENCOUNTER_RULES: EncounterRules = preload("res://src/rooms/encounter_rules.tres")
const LAYOUT_RULES: LayoutRules = preload("res://src/rooms/layout_rules.tres")
const PLACEMENT_RULES: PlacementRules = preload("res://src/rooms/placement_rules.tres")
const ZONES: Array[String] = ["gothic_crypt", "black_sun", "blind_mine", "bone_chapel", "burnt_library",
	"frozen_prison", "hungry_kitchens", "overgrown_ruins", "root_heart", "sunken_canals"]
const SPEED: float = 5.0
const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

var _made: Array[GeneratedRoom] = []


func test_a_body_reaches_every_door_of_a_hundred_rooms() -> void:
	var rooms: Array[GeneratedRoom] = _rooms(100)
	var shapes: Dictionary[int, int] = {}
	for index: int in rooms.size():
		var layout: RoomLayout = rooms[index].layout
		shapes[layout.shape] = shapes.get(layout.shape, 0) + 1
		var view: RoomView = auto_free(RoomView.new())
		add_child(view)
		view.build_solids(rooms[index], index)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var doors: Array[RoomLayout.Doorway] = layout.exits.duplicate()
		doors.append(layout.side_exit)
		for door: RoomLayout.Doorway in doors:
			assert_str(_walk(view, layout, door)) \
				.override_failure_message("room %d, shape %d, door %s: %s" % [index, layout.shape, door.cell, _walk(view, layout, door)]) \
				.is_empty()
		view.free()
	# Every floor plan was walked, not only the easy ones.
	assert_int(shapes.size()).is_equal(6)


## Enemies search their way over joined cells, so a body must fit through every one of these steps.
func test_a_body_can_take_every_step_near_a_slope() -> void:
	var steps: int = 0
	for room: GeneratedRoom in _stepped_rooms(8):
		var layout: RoomLayout = room.layout
		var view: RoomView = auto_free(RoomView.new())
		add_child(view)
		view.build_solids(room, 1)
		await get_tree().physics_frame
		await get_tree().physics_frame
		for y: int in layout.size.y:
			for x: int in layout.size.x:
				var cell: Vector2i = Vector2i(x, y)
				if not _is_free(layout, cell) or not _is_near_a_slope(layout, cell):
					continue
				for side: Vector2i in SIDES:
					var next: Vector2i = cell + side
					if not layout.is_joined(cell, next) or not _is_free(layout, next):
						continue
					steps += 1
					var problem: String = _cross(view, cell, next)
					assert_str(problem).override_failure_message(
						"shape %d, %s -> %s: %s" % [layout.shape, cell, next, problem]).is_empty()
		view.free()
	assert_int(steps).is_greater(1000)


func test_everything_stands_on_the_floor() -> void:
	for room: GeneratedRoom in _stepped_rooms(12):
		var view: RoomView = auto_free(RoomView.new())
		add_child(view)
		view.build_solids(room, 1)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var points: Array[Vector2] = []
		for group: PackedVector2Array in room.placement.groups:
			points.append_array(group)
		for cell: Vector2i in room.placement.plants + [room.placement.item]:
			points.append(RoomLayout.middle(cell))
		for y: int in range(1, room.layout.size.y, 2):
			for x: int in range(1, room.layout.size.x, 2):
				if room.layout.has_floor(Vector2i(x, y)):
					points.append(Vector2(x + 0.25, y + 0.6))
		for point: Vector2 in points:
			var at: Vector3 = view.to_world(point)
			var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at + Vector3.UP, at + Vector3.DOWN)
			var hit: Dictionary = view.get_world_3d().direct_space_state.intersect_ray(ray)
			assert_float((hit["position"] as Vector3).y).is_equal_approx(at.y, 0.02)
		view.free()


func test_the_foot_of_the_walls_leaves_doors_and_niches_free() -> void:
	for room: GeneratedRoom in _rooms(12):
		var view: RoomView = auto_free(RoomView.new())
		add_child(view)
		view.build_solids(room, 1)
		for edge: RoomShape.Edge in view.shape.edges:
			var covered: int = 0
			for part: RoomShape.Edge in view.shape.free_parts(edge):
				covered += part.length()
				for door: RoomLayout.Doorway in room.layout.doorways():
					assert_bool(door.direction == part.outward and part.area.grow(1).has_point(door.cell)).is_false()
				for niche: RoomShape.Niche in view.shape.niches:
					assert_bool(Rect2i(part.area.position + part.outward, part.area.size).intersects(niche.area)).is_false()
			assert_int(covered).is_less_equal(edge.length())
		view.free()


## Looks at the finished room: nothing may hang or stand in front of the darkness of a door.
func test_nothing_covers_the_doors() -> void:
	var look: ZoneLook = load("res://assets/zones/gothic_crypt.tres").duplicate()
	look.hanging_rate = 1.0
	for room: GeneratedRoom in _rooms(4):
		var view: RoomView = auto_free(RoomView.new())
		add_child(view)
		view.build(look, room, 1)
		for node: Node in view.find_children("*", "MeshInstance3D", true, false):
			var part: MeshInstance3D = node as MeshInstance3D
			var triangles: TriangleMesh = part.mesh.generate_triangle_mesh()
			if triangles == null:
				continue
			for door: RoomLayout.Doorway in room.layout.doorways():
				var place: Transform3D = part.global_transform.affine_inverse() * view.door_transform(door)
				for x: float in [-0.7, 0.0, 0.7]:
					for y: float in [0.2, 1.0, 1.8, 2.6]:
						var hit: Dictionary = triangles.intersect_segment(
							place * Vector3(x, y, 1.0), place * Vector3(x, y, 0.1))
						assert_bool(hit.is_empty()).override_failure_message(
							"%s covers the door at %s" % [part.name, door.cell]).is_true()
		view.free()


func test_columns_are_solid_and_leave_plants_free() -> void:
	var columns: int = 0
	for room: GeneratedRoom in _rooms(6):
		var view: RoomView = auto_free(RoomView.new())
		add_child(view)
		view.build_solids(room, 1)
		await get_tree().physics_frame
		await get_tree().physics_frame
		for edge: RoomShape.Edge in view.shape.edges:
			if edge.is_ruin or edge.length() < 3:
				continue
			for share: float in view._column_spots(edge):
				columns += 1
				var from: Vector3 = view._along(edge, share, 1.0) + Vector3.UP
				var to: Vector3 = view._along(edge, share, 0.0) + Vector3.UP
				var hit: Dictionary = view.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to))
				assert_float((hit["position"] as Vector3).distance_to(to)).is_equal_approx(RoomView.COLUMN_DEPTH, 0.01)
				for plant: Vector2i in room.placement.plants:
					assert_float(view.to_world(RoomLayout.middle(plant)).distance_to(to)).is_greater(1.0)
		view.free()
	assert_int(columns).is_greater(30)


func test_a_missing_look_is_named() -> void:
	var view: RoomView = auto_free(RoomView.new())
	add_child(view)
	await assert_error(func() -> void: view.build(null, _rooms(1)[0], 1)) \
		.is_push_error("Zone hall cannot be built: no look is set")
	assert_object(view.shape).is_null()


func test_a_room_is_built_only_once() -> void:
	var rooms: Array[GeneratedRoom] = _rooms(2)
	var view: RoomView = auto_free(RoomView.new())
	add_child(view)
	view.build_solids(rooms[0], 1)
	var parts: int = view.get_child_count()
	await assert_error(func() -> void: view.build(load("res://assets/zones/gothic_crypt.tres"), rooms[1], 1)) \
		.is_push_error("This room is already built. Every room needs its own RoomView.")
	assert_int(view.get_child_count()).is_equal(parts)


func test_the_preview_is_gone_inside_the_game() -> void:
	var game: Node3D = auto_free(Node3D.new())
	add_child(game)
	var view: RoomView = SCENE.instantiate()
	game.add_child(view)
	assert_object(view.shape).is_null()
	assert_int(view.get_child_count()).is_equal(0)


func test_walls_and_niches_stop_a_body() -> void:
	for index: int in 12:
		var room: GeneratedRoom = _rooms(12)[index]
		var view: RoomView = auto_free(RoomView.new())
		add_child(view)
		view.build_solids(room, index)
		await get_tree().physics_frame
		await get_tree().physics_frame
		for edge: RoomShape.Edge in view.shape.edges:
			var start: Vector2 = Vector2(edge.area.position) + Vector2(edge.area.size) * 0.5
			if room.layout.has_block(Vector2i(start.floor())) or not room.layout.has_floor(Vector2i(start.floor())):
				continue
			var body: CharacterBody3D = _body(view, view.to_world(start) + Vector3.UP * 0.1)
			var out: Vector3 = Vector3(edge.outward.x, 0, -edge.outward.y)
			var from: Vector3 = body.position
			for step: int in 40:
				body.velocity = out * SPEED
				body.move_and_slide()
			assert_float((body.position - from).dot(out)).is_less(0.3)
			body.free()
		view.free()


func test_every_zone_builds_a_room() -> void:
	var room: GeneratedRoom = _rooms(1)[0]
	for zone: String in ZONES:
		var view: RoomView = auto_free(RoomView.new())
		add_child(view)
		view.build(load("res://assets/zones/%s.tres" % zone), room, 5)
		assert_int(view.find_children("Niche*", "ZoneBuilder", false, false).size()).is_equal(view.shape.niches.size())
		assert_int(view.find_children("*", "MeshInstance3D", true, false).size()).is_greater(10)
		view.free()


func test_no_built_surface_is_empty() -> void:
	var rooms: Array[GeneratedRoom] = _rooms(8)
	for zone: String in ZONES:
		for index: int in rooms.size():
			var view: RoomView = auto_free(RoomView.new())
			add_child(view)
			view.build(load("res://assets/zones/%s.tres" % zone), rooms[index], index)
			for mesh: Node in view.find_children("*", "MeshInstance3D", true, false):
				assert_int((mesh as MeshInstance3D).mesh.get_surface_count()) \
					.override_failure_message("%s, room %d: %s is empty" % [zone, index, mesh.get_path()]).is_greater(0)
			view.free()


func test_mist_lies_on_the_lowest_floor() -> void:
	var depths: Dictionary[float, bool] = {}
	for room: GeneratedRoom in _rooms(40):
		if room.layout.shape in [RoomLayout.Shape.PIT, RoomLayout.Shape.HALL] and depths.size() < 2:
			var view: RoomView = auto_free(RoomView.new())
			view.position.y = 3.0
			add_child(view)
			view.build(load("res://assets/zones/gothic_crypt.tres"), room, 1)
			var mist: FogVolume = view.find_children("*", "FogVolume", false, false)[0]
			var ground: float = (mist.material as ShaderMaterial).get_shader_parameter(&"ground")
			assert_float(ground).is_equal_approx(3.0 + view.shape.lowest * RoomLayout.LEVEL, 0.001)
			depths[ground] = true
			view.free()
	assert_int(depths.size()).is_equal(2)


func test_exits_flare_up_when_the_way_is_open() -> void:
	var view: RoomView = auto_free(RoomView.new())
	add_child(view)
	view.build(load("res://assets/zones/gothic_crypt.tres"), _rooms(1)[0], 5)
	var lights: Array[OmniLight3D] = view.exit_lights()
	assert_int(lights.size()).is_equal(2)
	for light: OmniLight3D in lights:
		assert_float(light.light_energy).is_equal_approx(view.exit_energy, 0.001)
	view.flare_exits()
	await get_tree().create_timer(0.8).timeout
	for light: OmniLight3D in lights:
		assert_float(light.light_energy).is_equal_approx(view.exit_energy * view.exit_flare, 0.001)


func test_doors_stand_in_the_wall_and_face_the_room() -> void:
	for room: GeneratedRoom in _rooms(12):
		var view: RoomView = auto_free(RoomView.new())
		add_child(view)
		view.build_solids(room, 1)
		for door: RoomLayout.Doorway in room.layout.doorways():
			var place: Transform3D = view.door_transform(door)
			var inside: Vector3 = view.to_world(RoomLayout.middle(door.cell))
			assert_float((place * Vector3(0, 0, 0.5)).distance_to(inside)).is_less(0.01)
		view.free()


func test_the_scene_shows_a_room_by_itself() -> void:
	var view: RoomView = SCENE.instantiate()
	get_tree().root.add_child(view)
	assert_object(view.shape).is_not_null()
	view.free()


## Returns what went wrong, or nothing.
func _walk(view: RoomView, layout: RoomLayout, door: RoomLayout.Doorway) -> String:
	var path: Array[Vector2i] = _path(layout, layout.entrance, door)
	if path.is_empty():
		return "no path"
	var body: CharacterBody3D = _body(view, view.to_world(RoomLayout.middle(path[0])) + Vector3.UP * 0.1)
	var problem: String = ""
	for cell: Vector2i in path:
		var goal: Vector3 = view.to_world(RoomLayout.middle(cell))
		var steps: int = 0
		while Vector2(goal.x - body.position.x, goal.z - body.position.z).length() > 0.15:
			var way: Vector3 = (goal - body.position) * Vector3(1, 0, 1)
			var fall: float = 0.0 if body.is_on_floor() else body.velocity.y - 9.8 / 60.0
			body.velocity = way.normalized() * SPEED + Vector3.UP * fall
			body.move_and_slide()
			steps += 1
			# A metre takes 12 steps. Longer means that something holds the body back.
			if steps > 40:
				problem = "stuck at %s on the way to %s" % [body.position, cell]
				break
		if problem != "":
			break
	if problem == "" and body.position.distance_to(view.door_transform(door).origin) > 1.5:
		problem = "ended far from the door"
	body.free()
	return problem


func _cross(view: RoomView, from: Vector2i, to: Vector2i) -> String:
	var body: CharacterBody3D = _body(view, view.to_world(RoomLayout.middle(from)) + Vector3.UP * 0.15)
	var goal: Vector3 = view.to_world(RoomLayout.middle(to))
	for i: int in 40:
		var way: Vector3 = (goal - body.position) * Vector3(1, 0, 1)
		if way.length() < 0.15:
			break
		body.velocity = way.normalized() * SPEED + Vector3.UP * (0.0 if body.is_on_floor() else body.velocity.y - 9.8 / 60.0)
		body.move_and_slide()
	var missing: float = Vector2(goal.x - body.position.x, goal.z - body.position.z).length()
	body.free()
	return "" if missing < 0.15 else "%.2f m are missing" % missing


func _is_near_a_slope(layout: RoomLayout, cell: Vector2i) -> bool:
	for y: int in range(-1, 2):
		for x: int in range(-1, 2):
			var near: Vector2i = cell + Vector2i(x, y)
			if layout.has_floor(near) and layout.level(near) != layout.level(cell):
				return true
	return false


## The first galleries and pits.
func _stepped_rooms(amount: int) -> Array[GeneratedRoom]:
	var found: Array[GeneratedRoom] = []
	var galleries: int = 0
	@warning_ignore("integer_division")
	var half: int = amount / 2
	for room: GeneratedRoom in _rooms(150):
		var is_gallery: bool = room.layout.shape == RoomLayout.Shape.GALLERY
		if (is_gallery and galleries < half) or (room.layout.shape == RoomLayout.Shape.PIT and found.size() - galleries < half):
			found.append(room)
			galleries += int(is_gallery)
	assert_int(found.size()).is_equal(half * 2)
	return found


func _body(view: RoomView, at: Vector3) -> CharacterBody3D:
	var form: CapsuleShape3D = CapsuleShape3D.new()
	form.radius = 0.4
	form.height = 1.8
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = form
	collision.position = Vector3.UP * 0.9
	var body: CharacterBody3D = CharacterBody3D.new()
	body.add_child(collision)
	view.add_child(body)
	body.position = at
	return body


## Shortest way over cells that keep one cell away from walls, except right at the doors.
func _path(layout: RoomLayout, from: RoomLayout.Doorway, to: RoomLayout.Doorway) -> Array[Vector2i]:
	var came: Dictionary[Vector2i, Vector2i] = {from.cell: from.cell}
	var queue: Array[Vector2i] = [from.cell]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		if cell == to.cell:
			var path: Array[Vector2i] = [cell]
			while came[cell] != cell:
				cell = came[cell]
				path.push_front(cell)
			return path
		for side: Vector2i in SIDES:
			var next: Vector2i = cell + side
			if came.has(next) or not layout.is_joined(cell, next):
				continue
			var at_door: bool = (next - from.cell).length() < 2.0 or (next - to.cell).length() < 2.0
			if at_door or _is_free(layout, next):
				came[next] = cell
				queue.append(next)
	return []


func _is_free(layout: RoomLayout, cell: Vector2i) -> bool:
	for y: int in range(-1, 2):
		for x: int in range(-1, 2):
			if not layout.has_floor(cell + Vector2i(x, y)):
				return false
	return true


## The tests only read the rooms, so they share them.
func _rooms(amount: int) -> Array[GeneratedRoom]:
	if _made.size() < amount:
		_made = _generate(amount)
	return _made.slice(0, amount)


func _generate(amount: int) -> Array[GeneratedRoom]:
	var pool: Array[EnemyKind] = []
	for points: int in [1, 2, 3]:
		var kind: EnemyKind = EnemyKind.new()
		kind.points = points
		pool.append(kind)
	var rooms: Array[GeneratedRoom] = []
	var run_seed: int = 0
	while rooms.size() < amount:
		run_seed += 1
		var run: RunPlan = RunPlan.new(RUN_RULES, run_seed)
		var generator: RoomGenerator = RoomGenerator.new(run, ENCOUNTER_RULES, LAYOUT_RULES, PLACEMENT_RULES)
		for area: int in RunRules.AREAS:
			for room: int in run.rooms(area).size():
				if run.rooms(area)[room] in [RunRules.Room.NORMAL, RunRules.Room.ELITE] and rooms.size() < amount:
					rooms.append(generator.generate(area, room, 0, false, 1, pool))
	return rooms

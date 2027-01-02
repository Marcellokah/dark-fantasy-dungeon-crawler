extends GdUnitTestSuite
## Spec 007: the launch flight goes through the open gate into the dark, and touches nothing.

const MENU: String = "res://scenes/menu/main_menu.tscn"
const POINTS: int = 100
const CLEARANCE: float = 0.5


func test_flight_ends_inside_the_gate() -> void:
	var world: Node = _open()
	var end: Vector3 = (world.get_node("Camera") as MenuCamera).place_at(1.0)
	var gate: Vector3 = end - MenuBackdrop.CATHEDRAL
	# The back of the front wall is less than 3 m behind the middle of the gate.
	assert_float(gate.z).is_less(-3.0)
	assert_float(absf(gate.x)).is_less(3.0)
	assert_float(gate.y).is_between(0.0, 10.0)
	var hall: AABB = (world.get_node("Backdrop") as MenuBackdrop).gate_darkness.get_aabb()
	assert_bool(hall.has_point(end)).is_true()


func test_flight_keeps_away_from_everything_solid() -> void:
	var world: Node = _open()
	var camera: MenuCamera = world.get_node("Camera")
	(world.get_node("Party") as CampfireParty).set_players(PackedStringArray(["local", "friend"]))
	var body: StaticBody3D = StaticBody3D.new()
	world.add_child(body)
	for node: Node in world.find_children("*", "MeshInstance3D", true, false):
		var instance: MeshInstance3D = node
		# Sheets of fog and flames are air.
		if not instance.mesh is ArrayMesh:
			continue
		var faces: PackedVector3Array = instance.mesh.get_faces()
		var solid: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
		solid.backface_collision = true
		solid.set_faces(instance.global_transform * faces)
		var shape: CollisionShape3D = CollisionShape3D.new()
		shape.shape = solid
		body.add_child(shape)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space: PhysicsDirectSpaceState3D = camera.get_world_3d().direct_space_state
	var ball: SphereShape3D = SphereShape3D.new()
	# The camera also drifts around its path.
	ball.radius = CLEARANCE + camera.drift.length()
	var near: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	near.shape = ball
	# Proves that the walls are really there: the front wall beside the gate.
	near.transform.origin = MenuBackdrop.CATHEDRAL + Vector3(8, 5, 2.4)
	assert_array(space.intersect_shape(near, 1)).is_not_empty()
	var touched: PackedStringArray = []
	for i: int in POINTS:
		var flight: float = i / float(POINTS - 1)
		var at: Vector3 = camera.place_at(flight)
		near.transform.origin = at
		if not space.intersect_shape(near, 1).is_empty():
			touched.append("close at %.2f %s" % [flight, at])
		# Nothing is crossed between two points.
		if i > 0:
			var step: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(camera.place_at((i - 1) / float(POINTS - 1)), at)
			if not space.intersect_ray(step).is_empty():
				touched.append("crossed before %.2f %s" % [flight, at])
	assert_array(touched).is_empty()


func test_last_picture_shows_only_darkness() -> void:
	var world: Node = _open()
	var camera: MenuCamera = world.get_node("Camera")
	var backdrop: MenuBackdrop = world.get_node("Backdrop")
	camera.flight = 1.0
	camera._process(0.0)
	var walls: TriangleMesh = backdrop.gate_darkness.mesh.generate_triangle_mesh()
	var view: Basis = camera.global_transform.basis
	# Half the height and width of the picture one meter away, for a 21:9 window.
	var high: float = tan(deg_to_rad(camera.fov * 0.5))
	var wide: float = high * 64.0 / 27.0
	var open: PackedVector2Array = []
	for x: int in range(-5, 6):
		for y: int in range(-5, 6):
			var ray: Vector3 = view * Vector3(x * 0.2 * wide, y * 0.2 * high, -1.0)
			if walls.intersect_ray(camera.global_position, ray.normalized()).is_empty():
				open.append(Vector2(x, y))
	assert_array(open).is_empty()


func test_flight_starts_at_the_campfire_and_never_jumps() -> void:
	var camera: MenuCamera = _open().get_node("Camera")
	assert_vector(camera.place_at(0.0)).is_equal_approx(Vector3(-0.35, 1.75, 5.7), Vector3.ONE * 0.01)
	var length: float = 0.0
	var longest: float = 0.0
	var turn: float = 0.0
	for i: int in range(1, POINTS + 1):
		var step: float = camera.place_at(i / float(POINTS)).distance_to(camera.place_at((i - 1) / float(POINTS)))
		length += step
		longest = maxf(longest, step)
		turn = maxf(turn, camera.view_at(i / float(POINTS)).angle_to(camera.view_at((i - 1) / float(POINTS))))
	assert_float(longest).is_less(length * 0.03)
	# No sudden look to the side: at most 2 degrees between two points.
	assert_float(rad_to_deg(turn)).is_less(2.0)


func _open() -> Node:
	var menu: Node = auto_free((load(MENU) as PackedScene).instantiate())
	menu.save_path = "user://menu_camera_test_save.json"
	menu.settings_path = "user://menu_camera_test_settings.cfg"
	add_child(menu)
	return menu.get_node("World")

extends GdUnitTestSuite
## Spec 003: the sample halls load, differ, and can be walked through by two players.

const SCENES: Array[String] = [
	"overgrown_ruins", "sunken_canals", "hungry_kitchens", "gothic_crypt", "burnt_library",
	"frozen_prison", "bone_chapel", "blind_mine", "root_heart", "white_hall",
]


func test_every_hall_builds_with_its_own_look() -> void:
	var titles: Dictionary[String, bool] = {}
	var walls: Dictionary[String, bool] = {}
	var carvings: Dictionary[String, bool] = {}
	for id: String in SCENES:
		var hall: ZoneHall = _open(id)
		titles[hall.look.title] = true
		walls[str(hall.look.wall)] = true
		carvings[str(hall.look.carving)] = true
		assert_int(hall.find_children("*", "StaticBody3D", true, false).size()).is_greater(10)
	assert_int(titles.size()).is_equal(SCENES.size())
	assert_int(walls.size()).is_equal(SCENES.size())
	assert_int(carvings.size()).is_equal(SCENES.size())


func test_light_sources_follow_the_zone() -> void:
	var crypt: ZoneHall = _open("gothic_crypt")
	assert_int(_open("overgrown_ruins").torch_count()).is_greater(crypt.torch_count())
	assert_int(crypt.torch_count()).is_greater(0)
	var chapel: ZoneHall = _open("bone_chapel")
	assert_int(chapel.torch_count()).is_equal(0)
	assert_int(_candle_lights(chapel)).is_greater(_candle_lights(crypt) * 2)
	assert_int(chapel.candle_spots().size()).is_greater(crypt.candle_spots().size() * 2)


func test_a_zone_can_have_no_falling_light() -> void:
	var hall: ZoneHall = auto_free(ZoneHall.new())
	hall.look = (load("res://assets/zones/gothic_crypt.tres") as ZoneLook).duplicate()
	hall.look.shaft_energy = 0.0
	add_child(hall)
	assert_array(hall.find_children("*", "SpotLight3D", true, false)).is_empty()
	assert_array(_open("gothic_crypt").find_children("*", "SpotLight3D", true, false)).is_not_empty()


func test_candles_stand_on_something() -> void:
	for id: String in SCENES:
		var hall: ZoneHall = _open(id)
		await await_physics()
		for spot: Vector3 in hall.candle_spots():
			for edge: float in [-0.04, 0.04]:
				var from: Vector3 = spot + Vector3(0, 3, edge)
				var hit: Dictionary = hall.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 5.0))
				assert_float((hit["position"] as Vector3).y).override_failure_message("candle at %s in %s" % [spot, id]).is_equal_approx(spot.y, 0.01)
		remove_child(hall)


func test_wall_stones_never_overlap() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	for random_seed: int in 20:
		rng.seed = random_seed
		var stones: Array[Rect2] = ZoneHall.scatter_stones(rng, 40)
		assert_int(stones.size()).is_greater(15)
		for i: int in stones.size():
			for other: int in i:
				assert_bool(stones[i].intersects(stones[other])).is_false()


func test_both_players_can_walk_to_the_far_end() -> void:
	for id: String in SCENES:
		var hall: ZoneHall = _open(id)
		var spawns: Array[Node] = hall.find_children("Spawn*", "Marker3D", false, false)
		assert_int(spawns.size()).is_equal(2)
		for spawn: Marker3D in spawns:
			var body: CharacterBody3D = _walker(hall, spawn.position)
			await await_physics()
			assert_object(body.move_and_collide(Vector3(-body.position.x, 0, 0))).is_null()
			assert_object(body.move_and_collide(Vector3(0, 0, ZoneHall.FAR + 0.6 - body.position.z))).is_null()
			assert_object(body.move_and_collide(Vector3.DOWN)).override_failure_message("no floor in %s" % id).is_not_null()
			body.free()


func test_end_walls_stop_the_player() -> void:
	for id: String in SCENES:
		var hall: ZoneHall = _open(id)
		for end: int in [-1, 1]:
			var body: CharacterBody3D = _walker(hall, Vector3.ZERO)
			await await_physics()
			assert_object(body.move_and_collide(Vector3(0, 0, end * 40.0))).is_not_null()
			assert_float(absf(body.position.z)).is_between(19.0, ZoneHall.NEAR)
			body.free()
		remove_child(hall)


func test_wall_columns_are_solid() -> void:
	var hall: ZoneHall = _open("bone_chapel")
	for side: int in [-1, 1]:
		var body: CharacterBody3D = _walker(hall, Vector3(0, 0, ZoneHall.NEAR - 3.3))
		await await_physics()
		body.move_and_collide(Vector3(side * 20.0, 0, 0))
		# Column front at 6.625 m, minus the 0.4 m radius of the body.
		assert_float(absf(body.position.x)).is_less(6.23)
		body.free()


func test_end_columns_are_solid() -> void:
	var hall: ZoneHall = _open("bone_chapel")
	for end: int in [-1, 1]:
		var body: CharacterBody3D = _walker(hall, Vector3(1.5, 0, 0))
		await await_physics()
		body.move_and_collide(Vector3(0, 0, end * 40.0))
		# Column front at 19.625 m, minus the 0.4 m radius of the body.
		assert_float(absf(body.position.z)).is_between(19.0, 19.23)
		body.free()


func test_air_follows_the_zone_data() -> void:
	var hall: ZoneHall = auto_free(ZoneHall.new())
	hall.look = (load("res://assets/zones/gothic_crypt.tres") as ZoneLook).duplicate()
	hall.look.fog_density = 0.123
	hall.look.haze_density = 0.045
	hall.look.corner_shadow = 0.0
	add_child(hall)
	var air: Environment = (hall.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	assert_float(air.fog_density).is_equal_approx(0.123, 0.0001)
	assert_float(air.volumetric_fog_density).is_equal_approx(0.045, 0.0001)
	assert_bool(air.ssao_enabled).is_false()
	hall = auto_free(ZoneHall.new())
	hall.look = (load("res://assets/zones/gothic_crypt.tres") as ZoneLook).duplicate()
	hall.look.corner_shadow = 0.7
	add_child(hall)
	air = (hall.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	assert_float(air.ssao_intensity).is_equal_approx(0.7, 0.0001)


func test_side_walls_stop_the_player() -> void:
	for id: String in SCENES:
		var hall: ZoneHall = _open(id)
		for side: int in [-1, 1]:
			var body: CharacterBody3D = _walker(hall, Vector3(0, 0, 18.5))
			await await_physics()
			# Beside the last column, so only the wall itself can stop the body.
			assert_object(body.move_and_collide(Vector3(side * 20.0, 0, 0))).is_not_null()
			assert_float(absf(body.position.x)).is_greater(6.5)
			assert_float(absf(body.position.x)).is_less(ZoneHall.HALF_WIDTH)
			body.free()


func await_physics() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame


func _candle_lights(hall: ZoneHall) -> int:
	return hall.find_children("*", "OmniLight3D", true, false).filter(func(light: OmniLight3D) -> bool: return not light.shadow_enabled).size()


func _open(id: String) -> ZoneHall:
	var hall: ZoneHall = auto_free((load("res://scenes/zones/%s.tscn" % id) as PackedScene).instantiate())
	add_child(hall)
	return hall


func _walker(hall: ZoneHall, at: Vector3) -> CharacterBody3D:
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = capsule
	var body: CharacterBody3D = CharacterBody3D.new()
	body.add_child(shape)
	body.position = at + Vector3.UP * 0.95
	hall.add_child(body)
	return body

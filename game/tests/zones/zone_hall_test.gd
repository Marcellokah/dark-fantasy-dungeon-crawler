extends GdUnitTestSuite
## Spec 003: the three sample halls load, differ, and can be walked through by two players.

const SCENES: Array[String] = ["overgrown_ruins", "gothic_crypt", "bone_chapel"]


func test_every_hall_builds_with_its_own_look() -> void:
	var titles: Dictionary[String, bool] = {}
	for id: String in SCENES:
		var hall: ZoneHall = _open(id)
		titles[hall.look.title] = true
		assert_int(hall.find_children("*", "StaticBody3D", true, false).size()).is_greater(10)
	assert_int(titles.size()).is_equal(3)


func test_light_sources_follow_the_zone() -> void:
	var crypt: ZoneHall = _open("gothic_crypt")
	assert_int(_open("overgrown_ruins").torch_count()).is_greater(crypt.torch_count())
	assert_int(crypt.torch_count()).is_greater(0)
	var chapel: ZoneHall = _open("bone_chapel")
	assert_int(chapel.torch_count()).is_equal(0)
	assert_int(chapel.look.candle_groups).is_greater(crypt.look.candle_groups)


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


func test_side_walls_stop_the_player() -> void:
	for id: String in SCENES:
		var hall: ZoneHall = _open(id)
		for side: int in [-1, 1]:
			var body: CharacterBody3D = _walker(hall, Vector3(0, 0, 17))
			await await_physics()
			assert_object(body.move_and_collide(Vector3(side * 20.0, 0, 0))).is_not_null()
			assert_float(absf(body.position.x)).is_less(ZoneHall.HALF_WIDTH)
			body.free()


func await_physics() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame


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

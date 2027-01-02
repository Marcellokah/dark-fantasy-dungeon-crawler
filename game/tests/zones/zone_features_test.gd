extends GdUnitTestSuite
## Spec 004: what only single zones have.


func test_large_objects_are_solid() -> void:
	for id: String in ["hungry_kitchens", "burnt_library", "frozen_prison"]:
		var hall: ZoneHall = _open(id)
		await _physics()
		var blocked: int = 0
		for bay: int in ZoneHall.BAYS:
			for side: int in [-1, 1]:
				var from: Vector3 = Vector3(side * 5.0, 1.0, ZoneHall.bay_z(bay))
				var hit: Dictionary = hall.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.RIGHT * side * 5.0))
				if absf((hit["position"] as Vector3).x) < ZoneHall.HALF_WIDTH - 0.2:
					blocked += 1
		# The prison has a prisoner in every second section, the others fill all of them.
		assert_int(blocked).override_failure_message("%s: %d" % [id, blocked]).is_equal(6 if id == "frozen_prison" else 12)
		remove_child(hall)


func test_nothing_hangs_into_the_way() -> void:
	var look: ZoneLook = (load("res://assets/zones/hungry_kitchens.tres") as ZoneLook).duplicate()
	look.hanging_rate = 0.0
	look.features = []
	var bare: int = _hall(look).get_child_count()
	look.features = [HookFeature.new()]
	var hall: ZoneHall = _hall(look)
	assert_int(hall.get_child_count()).is_greater(bare + 100)
	var low: Array[String] = []
	for mesh: MeshInstance3D in hall.find_children("*", "MeshInstance3D", false, false):
		var box: AABB = mesh.transform * mesh.get_aabb()
		if box.position.y > 0.2 and box.position.y < 2.6:
			low.append(str(box))
	assert_array(low).is_empty()


func test_white_hall_has_no_light_source_and_no_shadow() -> void:
	var hall: ZoneHall = _open("white_hall")
	assert_array(hall.find_children("*", "Light3D", true, false)).is_empty()
	var world: WorldEnvironment = hall.find_children("*", "WorldEnvironment", true, false)[0]
	assert_bool(world.environment.ssao_enabled).is_false()


func test_only_the_lanterns_light_the_mine() -> void:
	var hall: ZoneHall = _open("blind_mine")
	var strong: Array[Node] = hall.find_children("*", "Light3D", true, false).filter(func(light: Light3D) -> bool: return light.light_energy > 1.0)
	assert_int(strong.size()).is_equal(2)
	for light: Light3D in strong:
		var nearest: float = INF
		for spawn: Marker3D in hall.find_children("Spawn*", "Marker3D", false, false):
			nearest = minf(nearest, light.position.distance_to(spawn.position))
		assert_float(nearest).is_less(1.5)


func test_walkway_between_the_water_stays_dry() -> void:
	var hall: ZoneHall = _open("sunken_canals")
	var sheets: int = 0
	for mesh: MeshInstance3D in hall.find_children("*", "MeshInstance3D", false, false):
		if mesh.mesh is PlaneMesh and not mesh.mesh is QuadMesh:
			sheets += 1
			var box: AABB = mesh.transform * mesh.get_aabb()
			assert_float(minf(absf(box.position.x), absf(box.end.x))).is_greater_equal(2.5)
			assert_float(box.position.y).is_greater(0.0)
	assert_int(sheets).is_equal(2)


func test_heartbeat_is_strongest_at_its_start_and_never_dark() -> void:
	assert_float(PulseLight.beat(0.0)).is_equal_approx(1.0, 0.05)
	assert_float(PulseLight.beat(0.9)).is_less(0.05)
	assert_float(PulseLight.beat(0.28)).is_greater(PulseLight.beat(0.15))
	var light: PulseLight = auto_free(PulseLight.new())
	light.peak = 2.0
	add_child(light)
	light._process(0.0)
	assert_float(light.light_energy).is_between(2.0 * light.rest, 2.0)


func _open(id: String) -> ZoneHall:
	var hall: ZoneHall = auto_free((load("res://scenes/zones/%s.tscn" % id) as PackedScene).instantiate())
	add_child(hall)
	return hall


func _hall(look: ZoneLook) -> ZoneHall:
	var hall: ZoneHall = auto_free(ZoneHall.new())
	hall.look = look
	add_child(hall)
	return hall


func _physics() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame

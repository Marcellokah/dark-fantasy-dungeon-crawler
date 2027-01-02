extends GdUnitTestSuite
## Spec 004: what only single zones have.


func test_large_objects_are_solid() -> void:
	for id: String in ["sunken_canals", "hungry_kitchens", "burnt_library", "frozen_prison"]:
		var hall: ZoneHall = _open(id)
		await _physics()
		var blocked: int = 0
		for bay: int in ZoneHall.BAYS:
			for side: int in [-1, 1]:
				var from: Vector3 = Vector3(side * 5.0, 1.0, ZoneHall.bay_z(bay))
				var hit: Dictionary = hall.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.RIGHT * side * 5.0))
				if absf((hit["position"] as Vector3).x) < ZoneHall.HALF_WIDTH - 0.2:
					blocked += 1
		# The canals have a grate in every second section, the others fill all of them.
		assert_int(blocked).override_failure_message("%s: %d" % [id, blocked]).is_equal(6 if id == "sunken_canals" else 12)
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


func test_every_chain_reaches_the_vault() -> void:
	var tops: Dictionary[Vector2, float] = {}
	var look: ZoneLook = (load("res://assets/zones/hungry_kitchens.tres") as ZoneLook).duplicate()
	look.features = [HookFeature.new()]
	for mesh: MeshInstance3D in _hall(look).find_children("*", "MeshInstance3D", false, false):
		if mesh.position.y < 2.6:
			continue
		var spot: Vector2 = Vector2(mesh.position.x, mesh.position.z)
		tops[spot] = maxf(tops.get(spot, 0.0), (mesh.transform * mesh.get_aabb()).end.y)
	var chains: int = 0
	for spot: Vector2 in tops:
		# Hook tips stand beside their chain and are the only other pieces.
		if tops[spot] < 5.0:
			continue
		chains += 1
		assert_float(tops[spot]).is_greater_equal(ZoneHall.vault_height(absf(spot.x)))
		assert_bool(absf(spot.y - ZoneHall.bay_z(ZoneHall.BROKEN_RIB)) < 1.0 and absf(spot.x) < ZoneHall.BROKEN_HALF_WIDTH).is_false()
	assert_int(chains).is_equal(28)


func test_every_feature_of_every_zone_builds_something() -> void:
	var expected: Dictionary[String, Array] = {
		"sunken_canals": ["WaterFeature", "GrateFeature"], "hungry_kitchens": ["FurnaceFeature", "HookFeature"], "burnt_library": ["BookshelfFeature"],
		"frozen_prison": ["MoonFeature", "IceFeature", "GrateFeature"], "blind_mine": ["MineFeature", "CrystalFeature"], "root_heart": ["RootFeature"],
	}
	for id: String in expected:
		var look: ZoneLook = (load("res://assets/zones/%s.tres" % id) as ZoneLook).duplicate()
		var features: Array[ZoneFeature] = look.features
		var names: Array[String] = []
		look.features = []
		var bare: int = _hall(look).get_child_count()
		for feature: ZoneFeature in features:
			names.append((feature.get_script() as Script).get_global_name())
			look.features = [feature]
			assert_int(_with_spawns(look).get_child_count() - 2).override_failure_message("%s builds nothing in %s" % [names.back(), id]).is_greater(bare)
		assert_array(names).override_failure_message("%s has %s" % [id, names]).contains(expected[id])


func test_white_hall_has_no_light_source_and_no_shadow() -> void:
	var hall: ZoneHall = _open("white_hall")
	assert_array(hall.find_children("*", "Light3D", true, false)).is_empty()
	var world: WorldEnvironment = hall.find_children("*", "WorldEnvironment", true, false)[0]
	assert_bool(world.environment.ssao_enabled).is_false()


func test_zones_lit_by_fire_or_veins_have_no_falling_light() -> void:
	for id: String in ["hungry_kitchens", "burnt_library", "root_heart"]:
		assert_array(_open(id).find_children("*", "SpotLight3D", true, false)).override_failure_message(id).is_empty()


func test_all_hearts_beat_at_the_same_pace() -> void:
	var hall: ZoneHall = _open("root_heart")
	var lights: Array[Node] = hall.find_children("*", "OmniLight3D", false, false).filter(func(light: OmniLight3D) -> bool: return light is PulseLight)
	assert_int(lights.size()).is_equal(6)
	for step: int in 12:
		for light: PulseLight in lights:
			light._process(0.1)
			assert_float(light.light_energy).is_equal_approx((lights[0] as PulseLight).light_energy, 0.001)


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
			# The whole sheet lies on one side of the walkway.
			assert_bool(box.position.x >= 2.5 or box.end.x <= -2.5).override_failure_message(str(box)).is_true()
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


func test_veins_beat_together_with_the_light() -> void:
	var hall: ZoneHall = _open("root_heart")
	var leaders: Array[Node] = hall.find_children("*", "OmniLight3D", false, false).filter(func(light: OmniLight3D) -> bool: return light is PulseLight and (light as PulseLight).veins != null)
	assert_int(leaders.size()).is_equal(1)
	var leader: PulseLight = leaders[0]
	var seen: Dictionary[float, bool] = {}
	for step: int in 12:
		leader._process(0.1)
		var strength: float = leader.veins.get_shader_parameter(&"strength")
		assert_float(leader.light_energy).is_equal_approx(leader.peak * lerpf(leader.rest, 1.0, strength), 0.001)
		seen[snappedf(strength, 0.01)] = true
	assert_int(seen.size()).is_greater(4)


func _open(id: String) -> ZoneHall:
	var hall: ZoneHall = auto_free((load("res://scenes/zones/%s.tscn" % id) as PackedScene).instantiate())
	add_child(hall)
	return hall


func _hall(look: ZoneLook) -> ZoneHall:
	var hall: ZoneHall = auto_free(ZoneHall.new())
	hall.look = look
	add_child(hall)
	return hall


func _with_spawns(look: ZoneLook) -> ZoneHall:
	var hall: ZoneHall = auto_free(ZoneHall.new())
	hall.look = look
	for i: int in 2:
		var spawn: Marker3D = Marker3D.new()
		spawn.name = "Spawn%d" % (i + 1)
		spawn.position = Vector3(-1.2 + i * 2.4, 0, 17)
		hall.add_child(spawn)
		spawn.owner = hall
	add_child(hall)
	return hall


func _physics() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame

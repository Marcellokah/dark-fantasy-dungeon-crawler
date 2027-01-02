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
		"frozen_prison": ["MoonFeature", "IceFeature", "GrateFeature"], "blind_mine": ["MineFeature", "CrystalFeature"], "root_heart": ["RootFeature"], "black_sun": ["BlackSunFeature"],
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


func test_only_the_black_sun_lights_its_hall() -> void:
	var hall: ZoneHall = _open("black_sun")
	var sun: MeshInstance3D = hall.get_node("BlackSun")
	assert_float(sun.position.z).is_between(ZoneHall.FAR, ZoneHall.FAR + 1.0)
	var lights: Array[Node] = hall.find_children("*", "Light3D", true, false)
	assert_array(lights).is_not_empty()
	for light: Light3D in lights:
		assert_float(light.position.distance_to(sun.position)).is_less(3.0)
		assert_float(light.light_energy).is_less_equal(4.0)
	# The hall it replaced was so bright that it hurt the eyes.
	for tones: PackedColorArray in [hall.look.wall, hall.look.floor_tones]:
		for tone: Color in tones:
			assert_float(tone.get_luminance()).is_less(0.45)
	assert_float(hall.look.fog_color.get_luminance()).is_less(0.1)


func test_every_zone_has_living_air() -> void:
	for id: String in ["overgrown_ruins", "sunken_canals", "hungry_kitchens", "gothic_crypt", "burnt_library", "frozen_prison", "bone_chapel", "blind_mine", "root_heart", "black_sun"]:
		var hall: ZoneHall = _open(id)
		var mist: Array[Node] = hall.find_children("*", "FogVolume", true, false)
		assert_int(mist.size()).override_failure_message("no mist in %s" % id).is_equal(1)
		assert_float(((mist[0] as FogVolume).material as ShaderMaterial).get_shader_parameter(&"density")).is_equal_approx(hall.look.mist_density, 0.001)
		assert_float(hall.look.mist_density).is_greater(0.2)
		assert_bool(((mist[0] as FogVolume).material as ShaderMaterial).get_shader_parameter(&"color") == hall.look.mist_color).is_true()
		assert_float((mist[0] as FogVolume).size.x).is_greater_equal(ZoneHall.HALF_WIDTH * 2.0)
		assert_float((mist[0] as FogVolume).size.z).is_greater_equal(ZoneHall.NEAR - ZoneHall.FAR)
		for cloud: ParticleCloud in _clouds(hall):
			assert_bool(cloud.emitting).is_true()
		# Something floats through the whole hall, not only beside the fires.
		var wide: Array[ParticleCloud] = _clouds(hall).filter(func(cloud: ParticleCloud) -> bool: return (cloud.process_material as ParticleProcessMaterial).emission_box_extents.z * 2.0 >= ZoneHall.NEAR - ZoneHall.FAR)
		assert_array(wide).override_failure_message("still air in %s" % id).is_not_empty()


func test_a_zone_can_have_no_mist() -> void:
	var look: ZoneLook = (load("res://assets/zones/gothic_crypt.tres") as ZoneLook).duplicate()
	look.mist_density = 0.0
	assert_array(_hall(look).find_children("*", "FogVolume", true, false)).is_empty()


func test_every_fire_throws_sparks_and_smoke() -> void:
	# Torches of the ruins, furnaces of the kitchen, burning shelves of the library.
	var fires: Dictionary[String, int] = {"overgrown_ruins": 6, "hungry_kitchens": 6, "burnt_library": 4}
	for id: String in fires:
		var hall: ZoneHall = _open(id)
		var burning: Array[Node] = hall.find_children("*", "OmniLight3D", false, false).filter(func(light: OmniLight3D) -> bool: return light.shadow_enabled)
		assert_int(burning.size()).override_failure_message("%s: %d" % [id, burning.size()]).is_equal(fires[id])
		for light: OmniLight3D in burning:
			for shader: Shader in [ParticleCloud.SPARK, ParticleCloud.PUFF]:
				assert_bool(_has_cloud_near(hall, light.position, shader)).override_failure_message("%s at %s" % [id, light.position]).is_true()


func test_every_cauldron_steams() -> void:
	var hall: ZoneHall = _open("hungry_kitchens")
	for bay: int in ZoneHall.BAYS:
		var side: int = 1 if bay % 2 == 0 else -1
		assert_bool(_has_cloud_near(hall, Vector3(side * 6.0, 1.4, ZoneHall.bay_z(bay)), ParticleCloud.PUFF)).is_true()


func test_moonbeams_leave_an_enemy_visible() -> void:
	# At 5.0 the lit mist hid everything behind the beams.
	var beams: Array[Node] = _open("frozen_prison").find_children("*", "SpotLight3D", true, false)
	assert_int(beams.size()).is_equal(4)
	for beam: SpotLight3D in beams:
		assert_float(beam.light_volumetric_fog_energy).is_less_equal(3.0)


func test_falling_water_splashes() -> void:
	var hall: ZoneHall = _open("sunken_canals")
	var outlets: int = 0
	for sheet: MeshInstance3D in hall.find_children("*", "MeshInstance3D", false, false):
		var material: ShaderMaterial = (sheet.mesh.surface_get_material(0) as ShaderMaterial) if sheet.mesh is BoxMesh else null
		if material == null or material.shader != WaterFeature.SURFACE:
			continue
		outlets += 1
		for shader: Shader in [ParticleCloud.SPARK, ParticleCloud.PUFF]:
			assert_bool(_has_cloud_near(hall, sheet.position, shader)).is_true()
	assert_int(outlets).is_equal(6)


func test_particles_are_never_hidden_too_early() -> void:
	var cloud: ParticleCloud = auto_free(ParticleCloud.sparks(Color.WHITE, 1.0, Vector3.ONE, 10, 2.0, Vector3(4, 2, 6)))
	cloud.fly(Vector3.UP, 3.0, 10.0, Vector3.DOWN * 2.0)
	# Half of the area, 3 m/s for 2 s, and 4 m from the pull.
	assert_float(cloud.visibility_aabb.end.y).is_greater_equal(1.0 + 6.0 + 4.0)
	assert_float(cloud.visibility_aabb.position.z).is_less_equal(-3.0 - 6.0 - 4.0)
	# Swirling air carried particles up to 2.7 m out of the box in 4.5 s.
	var calm: ParticleCloud = auto_free(ParticleCloud.puffs(Color.WHITE, 1.0, 1.0, 10, 4.5, Vector3.ONE))
	var swirling: ParticleCloud = auto_free(ParticleCloud.puffs(Color.WHITE, 1.0, 1.0, 10, 4.5, Vector3.ONE))
	calm.fly(Vector3.UP, 0.7, 14.0)
	swirling.fly(Vector3.UP, 0.7, 14.0, Vector3.ZERO, 0.5)
	assert_float(swirling.visibility_aabb.end.x - calm.visibility_aabb.end.x).is_greater(2.7)


func test_mine_has_many_weak_crystals() -> void:
	var lights: Array[Node] = _open("blind_mine").find_children("*", "OmniLight3D", false, false).filter(func(light: OmniLight3D) -> bool: return not light.shadow_enabled)
	assert_int(lights.size()).is_greater_equal(30)
	for light: OmniLight3D in lights:
		assert_float(light.light_energy).is_between(0.8, 1.0)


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


func _clouds(hall: ZoneHall) -> Array[ParticleCloud]:
	var clouds: Array[ParticleCloud] = []
	clouds.assign(hall.get_children().filter(func(node: Node) -> bool: return node is ParticleCloud))
	return clouds


func _has_cloud_near(hall: ZoneHall, at: Vector3, shader: Shader) -> bool:
	return _clouds(hall).any(func(cloud: ParticleCloud) -> bool:
		return cloud.position.distance_to(at) < 2.2 and (cloud.draw_pass_1.surface_get_material(0) as ShaderMaterial).shader == shader)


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

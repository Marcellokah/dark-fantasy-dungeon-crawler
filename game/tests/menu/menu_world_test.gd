extends GdUnitTestSuite
## Spec 007: the painted cliff, the sky and the air of the menu.

const MENU: String = "res://scenes/menu/main_menu.tscn"

var _triangles: Dictionary[MeshInstance3D, TriangleMesh] = {}


func after_test() -> void:
	_triangles.clear()


@warning_ignore("unused_parameter")
func test_picture_is_coarse_and_text_stays_sharp(size: Vector2i, block: float, test_parameters: Array = [
	[Vector2i(1280, 720), 2.0], [Vector2i(1920, 1080), 3.0], [Vector2i(2560, 1080), 3.0],
]) -> void:
	var window: SubViewport = auto_free(SubViewport.new())
	window.size = size
	add_child(window)
	var menu: Node = _open(window)
	var screen: PixelScreen = menu.get_node("World/PixelScreen")
	var cover: ColorRect = screen.get_child(0)
	assert_float((cover.material as ShaderMaterial).get_shader_parameter(&"block")).is_equal(block)
	assert_vector(cover.size).is_equal(Vector2(size))
	assert_int((menu.get_node("Interface") as CanvasLayer).layer).is_greater(screen.layer)


func test_one_ground_mist_lies_on_the_cliff() -> void:
	var backdrop: MenuBackdrop = _open(self).get_node("World/Backdrop")
	var mist: Array[Node] = backdrop.get_parent().find_children("*", "FogVolume", true, false)
	assert_int(mist.size()).is_equal(1)
	var volume: FogVolume = mist[0]
	assert_bool(AABB(volume.position - volume.size * 0.5, volume.size).has_point(Vector3(1.3, 0.1, 0))).is_true()
	assert_float((volume.material as ShaderMaterial).get_shader_parameter(&"density")).is_equal_approx(backdrop.look.mist_density, 0.001)
	assert_float(backdrop.look.mist_density).is_greater(0.0)
	assert_float((volume.material as ShaderMaterial).get_shader_parameter(&"height")).is_equal_approx(backdrop.look.mist_height, 0.001)
	assert_float(backdrop.look.mist_height).is_greater(0.0)
	var world: WorldEnvironment = backdrop.find_children("*", "WorldEnvironment", true, false)[0]
	assert_bool(world.environment.volumetric_fog_enabled).is_true()


func test_fire_throws_sparks_and_smokes() -> void:
	var fire: Node3D = _open(self).get_node("World/Campfire")
	assert_array(_clouds_near(fire, ParticleCloud.SPARK)).is_not_empty()
	assert_array(_clouds_near(fire, ParticleCloud.PUFF)).is_not_empty()
	var smoke: Array[Node] = _clouds_near(fire, ParticleCloud.PUFF)
	# Smoke as dark as the night behind it cannot be seen.
	var look: MenuLook = (fire as Campfire).look
	assert_float(look.smoke_color.get_luminance()).is_greater(look.fog_color.get_luminance() * 1.5)
	var material: ShaderMaterial = (smoke[0] as GPUParticles3D).draw_pass_1.surface_get_material(0)
	assert_float(material.get_shader_parameter(&"opacity")).is_greater_equal(0.5)
	assert_that(material.get_shader_parameter(&"color")).is_equal(look.smoke_color)
	# Swirling air pushes some of the smoke down to the ground.
	var motion: ParticleProcessMaterial = (smoke[0] as GPUParticles3D).process_material
	assert_bool(motion.turbulence_enabled).is_false()
	assert_float(motion.gravity.y).is_greater_equal(0.0)
	assert_vector(motion.direction).is_equal(Vector3.UP)
	assert_float(motion.spread).is_less_equal(30.0)


func test_fire_lights_the_camp() -> void:
	var fire: Campfire = _open(self).get_node("World/Campfire")
	var lights: Array[Node] = fire.find_children("*", "OmniLight3D", true, false)
	assert_int(lights.size()).is_equal(1)
	var light: OmniLight3D = lights[0]
	assert_bool(light.is_visible_in_tree()).is_true()
	assert_float(light.omni_range).is_greater_equal(8.0)
	# Even its weakest flicker is bright.
	var weakest: float = INF
	for i: int in 200:
		fire._process(0.05)
		weakest = minf(weakest, light.light_energy)
	assert_float(weakest).is_greater(3.0)


func test_ash_drifts_over_the_whole_cliff() -> void:
	var backdrop: Node = _open(self).get_node("World/Backdrop")
	var clouds: Array[Node] = backdrop.find_children("*", "GPUParticles3D", true, false)
	assert_int(clouds.size()).is_equal(1)
	var ash: ParticleCloud = clouds[0]
	assert_float((ash.process_material as ParticleProcessMaterial).emission_box_extents.x).is_greater_equal(8.0)


func test_nothing_hints_at_the_black_sun() -> void:
	for node: Node in _open(self).find_children("*", "", true, false):
		var used: Array[Material] = []
		if node is GeometryInstance3D:
			used.append((node as GeometryInstance3D).material_override)
		if node is MeshInstance3D:
			used.append((node as MeshInstance3D).get_active_material(0))
		for material: Material in used:
			if material is ShaderMaterial:
				assert_str((material as ShaderMaterial).shader.resource_path).not_contains("black_sun")


func test_light_and_air_are_never_blue() -> void:
	var backdrop: Node = _open(self).get_node("World/Backdrop")
	var world: WorldEnvironment = backdrop.find_children("*", "WorldEnvironment", true, false)[0]
	var colors: Array[Color] = [world.environment.ambient_light_color, world.environment.fog_light_color, world.environment.volumetric_fog_albedo]
	for light: Node in backdrop.find_children("*", "Light3D", true, false):
		colors.append((light as Light3D).light_color)
	var sky: ShaderMaterial = world.environment.sky.sky_material
	for key: StringName in [&"zenith", &"horizon", &"moon_color", &"halo_color", &"cloud_color"]:
		colors.append(sky.get_shader_parameter(key))
	assert_int(colors.size()).is_equal(10)
	var sheets: int = 0
	for node: Node in backdrop.find_children("*", "MeshInstance3D", true, false):
		var material: ShaderMaterial = (node as MeshInstance3D).get_active_material(0) as ShaderMaterial
		if material != null and material.shader.resource_path.ends_with("fog_sheet.gdshader"):
			# Unset, the sheet would take the blue of its shader.
			assert_that(material.get_shader_parameter(&"tint")).is_not_null()
			colors.append(material.get_shader_parameter(&"tint"))
			sheets += 1
	assert_int(sheets).is_equal(6)
	for color: Color in colors:
		assert_float(color.b).override_failure_message("%s is blue" % color.to_html(false)).is_less_equal(color.g * 1.1)


func test_fog_sheets_thin_out_before_the_camera_crosses_them() -> void:
	var menu: MainMenu = _open(self)
	# The launch would put the camera back to the campfire.
	menu.set_process(false)
	var camera: MenuCamera = menu.get_node("World/Camera")
	var sheets: Dictionary[MeshInstance3D, float] = {}
	for node: Node in menu.get_node("World/Backdrop").find_children("*", "MeshInstance3D", true, false):
		var material: ShaderMaterial = (node as MeshInstance3D).get_active_material(0) as ShaderMaterial
		if material != null and material.shader.resource_path.ends_with("fog_sheet.gdshader"):
			sheets[node as MeshInstance3D] = 0.0
	await _process_nodes()
	# Whole at the campfire.
	var whole: Dictionary[MeshInstance3D, float] = {}
	for sheet: MeshInstance3D in sheets:
		whole[sheet] = _density(sheet)
		sheets[sheet] = whole[sheet]
	assert_array(whole.values().map(func(density: float) -> float: return snappedf(density, 0.001))).is_equal([0.4, 0.55, 0.6, 0.6, 0.65, 0.6])
	var wrong: PackedStringArray = []
	var crossed: int = 0
	var last_z: float = camera.global_position.z
	# As many frames as a New Game flight has at 30 FPS.
	for i: int in range(1, 151):
		camera.flight = i / 150.0
		await _process_nodes()
		var z: float = camera.global_position.z
		for sheet: MeshInstance3D in sheets:
			var part: float = _density(sheet) / whole[sheet]
			if absf(part - sheets[sheet] / whole[sheet]) > 0.15:
				wrong.append("sheet %.0f jumps at %.2f" % [sheet.position.z, camera.flight])
			if (last_z - sheet.position.z) * (z - sheet.position.z) <= 0.0:
				crossed += 1
				if part > 0.03:
					wrong.append("sheet %.0f is %.2f dense when crossed" % [sheet.position.z, part])
			sheets[sheet] = _density(sheet)
		last_z = z
	assert_int(crossed).is_equal(4)
	assert_array(wrong).is_empty()


func test_cliff_tree_and_gear_are_painted() -> void:
	var backdrop: MenuBackdrop = _open(self).get_node("World/Backdrop")
	var painted: Dictionary[Texture2D, bool] = {}
	for node: Node in backdrop.find_children("*", "MeshInstance3D", true, false):
		var material: StandardMaterial3D = (node as MeshInstance3D).get_active_material(0) as StandardMaterial3D
		if material != null and material.albedo_texture != null:
			assert_int(material.texture_filter).is_equal(BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS)
			painted[material.albedo_texture] = true
	# Ground, rock, wood, grass, leather, cloth, mountain and far stone.
	assert_int(painted.size()).is_equal(8)


func test_only_the_windows_are_left_unpainted_in_the_distance() -> void:
	var backdrop: MenuBackdrop = _open(self).get_node("World/Backdrop")
	var older: int = 0
	var brightest: float = 0.0
	for node: Node in backdrop.find_children("*", "MeshInstance3D", true, false):
		var material: ShaderMaterial = (node as MeshInstance3D).get_active_material(0) as ShaderMaterial
		if material != null and material.shader == BlockMeshBuilder.SURFACE:
			older += 1
			for color: Color in (node as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR] as PackedColorArray:
				brightest = maxf(brightest, color.get_luminance())
	assert_int(older).is_equal(1)
	assert_float(brightest).is_less(0.1)


func test_gate_is_open_six_meters_wide_and_ten_high() -> void:
	var backdrop: MenuBackdrop = _open(self).get_node("World/Backdrop")
	var gate: Vector3 = MenuBackdrop.CATHEDRAL
	var blocked: PackedVector3Array = []
	# From just before the door frames to well behind the front wall.
	for x: float in range(-12, 13):
		for y: float in range(0, 41):
			var from: Vector3 = gate + Vector3(x * 0.25, y * 0.25, 5.0)
			if not _first_hit(backdrop, from, from + Vector3(0, 0, -15)).is_empty():
				blocked.append(from)
	# Nothing solid stands between the rays either: the same space crossed sideways.
	for z: float in range(-10, 6):
		for y: float in range(0, 11):
			var from: Vector3 = gate + Vector3(-3, y, z)
			if not _first_hit(backdrop, from, from + Vector3(6, 0, 0)).is_empty():
				blocked.append(from)
	assert_array(blocked).is_empty()


func test_only_darkness_is_seen_through_the_gate() -> void:
	var backdrop: MenuBackdrop = _open(self).get_node("World/Backdrop")
	var gate: Vector3 = MenuBackdrop.CATHEDRAL
	# Places on the way of the launch flight.
	for eye: Vector3 in [Vector3(18, 4, -70), Vector3(27, -4, -122), gate + Vector3(0, 5, 20)]:
		for x: float in [-2.9, 0.0, 2.9]:
			for y: float in [0.5, 5.0, 9.9]:
				var through: Vector3 = gate + Vector3(x, y, 0)
				var hit: Dictionary = _first_hit(backdrop, through, through + (through - eye).normalized() * 80.0)
				assert_dict(hit).is_not_empty()
				if not hit.is_empty():
					assert_object(hit["mesh"]).override_failure_message("light behind the gate from %s at %s" % [eye, through]).is_same(backdrop.gate_darkness)
	# The real path, until the camera enters the gate.
	var camera: MenuCamera = backdrop.get_parent().get_node("Camera")
	var leaks: PackedStringArray = []
	for i: int in range(10, 21):
		var eye: Vector3 = camera.place_at(i / 20.0)
		for x: float in [-2.9, 0.0, 2.9]:
			for y: float in [0.5, 5.0, 9.9]:
				var through: Vector3 = gate + Vector3(x, y, 0)
				if eye.z < through.z + 3.0:
					continue
				var hit: Dictionary = _first_hit(backdrop, through, through + (through - eye).normalized() * 80.0)
				if hit.is_empty() or hit["mesh"] != backdrop.gate_darkness:
					leaks.append("from %s at %s" % [eye, through])
	assert_array(leaks).is_empty()
	var material: StandardMaterial3D = backdrop.gate_darkness.material_override
	assert_that(material.albedo_color).is_equal(Color.BLACK)
	assert_int(material.shading_mode).is_equal(BaseMaterial3D.SHADING_MODE_UNSHADED)
	assert_bool(material.disable_fog).is_true()
	# From the campfire only a second black layer is left, which fades into the fog like the walls around it.
	var far: StandardMaterial3D = material.next_pass as StandardMaterial3D
	assert_object(far).is_not_null()
	if far == null:
		return
	assert_that(far.albedo_color).is_equal(Color.BLACK)
	assert_int(far.shading_mode).is_equal(BaseMaterial3D.SHADING_MODE_UNSHADED)
	assert_bool(far.disable_fog).is_false()
	assert_int(far.distance_fade_mode).is_equal(BaseMaterial3D.DISTANCE_FADE_DISABLED)
	assert_int(far.transparency).is_equal(BaseMaterial3D.TRANSPARENCY_DISABLED)
	assert_int(material.distance_fade_mode).is_equal(BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA)
	var hall: AABB = backdrop.gate_darkness.get_aabb()
	for corner: int in 8:
		var at: Vector3 = hall.get_endpoint(corner)
		# Gone at the campfire, whole at the end of the flight.
		assert_float(material.distance_fade_min_distance).is_less(MenuCamera.PLACES[0].distance_to(at))
		assert_float(material.distance_fade_max_distance).is_greater(MenuCamera.PLACES[3].distance_to(at))
	assert_float(material.distance_fade_min_distance).is_greater(material.distance_fade_max_distance)


@warning_ignore("unused_parameter")
func test_distant_things_wear_their_own_stone(from: Vector3, to: Vector3, surface: MenuSurfaces.Surface, test_parameters: Array = [
	# The deck of the viaduct from above, a mountain and the cathedral from the front.
	[Vector3(7, 0, -46), Vector3(7, -30, -46), MenuSurfaces.Surface.FAR_STONE],
	[Vector3(-150, -40, -60), Vector3(-150, -40, -120), MenuSurfaces.Surface.MOUNTAIN],
	[MenuBackdrop.CATHEDRAL + Vector3(-21, 20, 30), MenuBackdrop.CATHEDRAL + Vector3(-21, 20, -20), MenuSurfaces.Surface.FAR_STONE],
]) -> void:
	var backdrop: MenuBackdrop = _open(self).get_node("World/Backdrop")
	var hit: Dictionary = _first_hit(backdrop, from, to)
	assert_dict(hit).is_not_empty()
	if hit.is_empty():
		return
	var material: StandardMaterial3D = (hit["mesh"] as MeshInstance3D).get_active_material(0) as StandardMaterial3D
	assert_object(material).is_not_null()
	if material == null:
		return
	var expected: Image = MenuSurfaces.new(backdrop.look).picture(surface)
	assert_bool(material.albedo_texture.get_image().get_data() == expected.get_data()).is_true()


func _density(sheet: MeshInstance3D) -> float:
	return (sheet.get_active_material(0) as ShaderMaterial).get_shader_parameter(&"density")


func _process_nodes() -> void:
	# The signal comes before the nodes are processed, so the second one proves that they were.
	await get_tree().process_frame
	await get_tree().process_frame


## The nearest solid surface between two points: {"mesh", "distance"}, or empty.
func _first_hit(backdrop: Node, from: Vector3, to: Vector3) -> Dictionary:
	var nearest: Dictionary = {}
	for node: Node in backdrop.find_children("*", "MeshInstance3D", true, false):
		var instance: MeshInstance3D = node
		# Sheets of fog are air.
		if not instance.mesh is ArrayMesh or not instance.get_aabb().intersects_segment(from, to):
			continue
		if not _triangles.has(instance):
			_triangles[instance] = instance.mesh.generate_triangle_mesh()
		var hit: Dictionary = _triangles[instance].intersect_segment(from, to)
		if hit.is_empty():
			continue
		var away: float = from.distance_to(hit["position"])
		if nearest.is_empty() or away < nearest["distance"]:
			nearest = {"mesh": instance, "distance": away}
	return nearest


func _open(parent: Node) -> Node:
	var menu: MainMenu = auto_free((load(MENU) as PackedScene).instantiate())
	menu.save_path = "user://test_menu_world.json"
	menu.settings_path = "user://test_menu_world.cfg"
	menu.apply_window = func() -> void: pass
	parent.add_child(menu)
	return menu


func _clouds_near(fire: Node3D, shader: Shader) -> Array[Node]:
	return fire.get_parent().find_children("*", "GPUParticles3D", true, false).filter(func(node: Node) -> bool:
		var cloud: GPUParticles3D = node
		var material: ShaderMaterial = cloud.draw_pass_1.surface_get_material(0) as ShaderMaterial
		return material != null and material.shader == shader and cloud.global_position.distance_to(fire.global_position) < 2.2)

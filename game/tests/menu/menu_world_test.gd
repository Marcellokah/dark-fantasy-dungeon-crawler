extends GdUnitTestSuite
## Spec 007: the painted cliff, the sky and the air of the menu.

const MENU: String = "res://scenes/menu/main_menu.tscn"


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
			colors.append(material.get_shader_parameter(&"tint"))
			sheets += 1
	assert_int(sheets).is_equal(6)
	for color: Color in colors:
		assert_float(color.b).override_failure_message("%s is blue" % color.to_html(false)).is_less_equal(color.g * 1.1)


func test_cliff_tree_and_gear_are_painted() -> void:
	var backdrop: MenuBackdrop = _open(self).get_node("World/Backdrop")
	var painted: Dictionary[Texture2D, bool] = {}
	for node: Node in backdrop.find_children("*", "MeshInstance3D", true, false):
		var material: StandardMaterial3D = (node as MeshInstance3D).get_active_material(0) as StandardMaterial3D
		if material != null and material.albedo_texture != null:
			assert_int(material.texture_filter).is_equal(BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS)
			painted[material.albedo_texture] = true
	# Ground, rock, wood, grass, leather and cloth.
	assert_int(painted.size()).is_equal(6)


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

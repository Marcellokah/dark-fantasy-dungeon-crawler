extends GdUnitTestSuite
## Spec 007: the colors of the menu and the textures painted from them.

const LOOK: String = "res://assets/menu/campfire.tres"


func test_shipped_look_has_no_mistakes() -> void:
	assert_array(_look().problems()).is_empty()


func test_equal_looks_paint_equal_pictures() -> void:
	var first: MenuSurfaces = MenuSurfaces.new(_look())
	var second: MenuSurfaces = MenuSurfaces.new(_look())
	for surface: MenuSurfaces.Surface in MenuSurfaces.Surface.values():
		assert_bool(first.picture(surface).get_data() == second.picture(surface).get_data()).is_true()


## The far stones once had a small picture between the rock and the wood. The pictures after it must not change.
func test_larger_far_stones_leave_the_other_pictures_alone() -> void:
	var look: MenuLook = _look().duplicate()
	# The draws of the old picture were counted with these. Tuning the shipped look must not fail here.
	look.texture_seed = 58
	look.growth_cover = 0.15
	look.wear = 1.0
	look.wall_rows = Vector2i(9, 15)
	look.wall_widths = Vector2i(12, 28)
	var painter: SurfacePainter = SurfacePainter.new(look)
	painter.masonry(look.floor_tones, Vector2i(14, 20), Vector2i(14, 30), 26, 0)
	painter.masonry(look.wall, look.wall_rows, look.wall_widths, 46, 26)
	painter.masonry(look.far_stone, Vector2i(9, 15), Vector2i(12, 28), 46, 26)
	var surfaces: MenuSurfaces = MenuSurfaces.new(look)
	var later: Array[MenuSurfaces.Surface] = [
		MenuSurfaces.Surface.WOOD, MenuSurfaces.Surface.STEEL, MenuSurfaces.Surface.CLOTH,
		MenuSurfaces.Surface.LEATHER, MenuSurfaces.Surface.GOLD, MenuSurfaces.Surface.GRASS,
	]
	var tones: Array[PackedColorArray] = [look.wood, look.steel, look.cloth, look.leather, look.gold, look.growth]
	for i: int in later.size():
		var expected: PackedByteArray = painter.blotches(tones[i]).get_image().get_data()
		assert_bool(surfaces.picture(later[i]).get_data() == expected).override_failure_message(
			"%s has a new picture" % MenuSurfaces.Surface.find_key(later[i])).is_true()


func test_ground_uses_only_the_given_colors() -> void:
	var look: MenuLook = _look()
	var allowed: Dictionary[String, bool] = {look.mortar.to_html(): true}
	for color: Color in look.floor_tones + look.growth:
		allowed[color.to_html()] = true
	assert_array(_strange_colors(MenuSurfaces.Surface.GROUND, allowed)).is_empty()


func test_character_surfaces_use_only_their_own_colors() -> void:
	var look: MenuLook = _look()
	var tones: Dictionary[MenuSurfaces.Surface, PackedColorArray] = {
		MenuSurfaces.Surface.WOOD: look.wood, MenuSurfaces.Surface.STEEL: look.steel, MenuSurfaces.Surface.CLOTH: look.cloth,
		MenuSurfaces.Surface.LEATHER: look.leather, MenuSurfaces.Surface.GOLD: look.gold,
	}
	for surface: MenuSurfaces.Surface in tones:
		var allowed: Dictionary[String, bool] = {}
		for color: Color in tones[surface]:
			allowed[color.to_html()] = true
		assert_array(_strange_colors(surface, allowed)).is_empty()


func test_stone_and_air_are_never_blue() -> void:
	var look: MenuLook = _look()
	var colors: PackedColorArray = look.wall + look.floor_tones + look.far_stone + look.growth
	colors.append_array([look.mortar, look.sky_color, look.moon_color, look.fog_color, look.ambient_color, look.mist_color])
	for color: Color in colors:
		assert_float(color.b).override_failure_message("%s is blue" % color.to_html(false)).is_less_equal(color.g * 1.1)


func test_missing_menu_color_is_named() -> void:
	var needed: Dictionary[String, int] = {"far_stone": 4, "wood": 3, "steel": 3, "cloth": 3, "leather": 3, "gold": 3, "wall": 4}
	for key: String in needed:
		var look: MenuLook = _look().duplicate()
		look.set(key, (look.get(key) as PackedColorArray).slice(0, needed[key] - 1))
		assert_array(look.problems()).contains_exactly(["%s needs %d colors, has %d" % [key, needed[key], needed[key] - 1]])


@warning_ignore("unused_parameter")
func test_blocks_get_the_texel_size_of_their_use(character: bool, density: float, test_parameters: Array = [[false, 16.0], [true, 32.0]]) -> void:
	var surfaces: MenuSurfaces = MenuSurfaces.new(_look())
	var builder: PaintedMeshBuilder = surfaces.character_blocks(MenuSurfaces.Surface.WOOD) if character else surfaces.world_blocks(MenuSurfaces.Surface.WOOD)
	builder.box(Vector3.ONE, Vector3.ZERO)
	var arrays: Array = (auto_free(builder.build()) as MeshInstance3D).mesh.surface_get_arrays(0)
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var width: int = surfaces.picture(MenuSurfaces.Surface.WOOD).get_width()
	# The first two corners lie across a 1 m face.
	assert_float((uvs[1] - uvs[0]).length() * width).is_equal_approx(density * sqrt(2.0), 0.01)


func test_one_look_is_painted_once() -> void:
	var look: MenuLook = _look()
	var first: MenuSurfaces = MenuSurfaces.shared(look)
	assert_object(MenuSurfaces.shared(look)).is_same(first)
	assert_object(MenuSurfaces.shared(look.duplicate())).is_not_same(first)


func _look() -> MenuLook:
	return load(LOOK)


func _strange_colors(surface: MenuSurfaces.Surface, allowed: Dictionary[String, bool]) -> Array[String]:
	var strange: Dictionary[String, bool] = {}
	var image: Image = MenuSurfaces.new(_look()).picture(surface)
	for y: int in image.get_height():
		for x: int in image.get_width():
			var code: String = image.get_pixel(x, y).to_html()
			if not allowed.has(code):
				strange[code] = true
	return strange.keys()


@warning_ignore("unused_parameter")
func test_stone_is_painted_from_its_own_colors(surface: MenuSurfaces.Surface, key: String, test_parameters: Array = [
	[MenuSurfaces.Surface.ROCK, "wall"], [MenuSurfaces.Surface.FAR_STONE, "far_stone"],
	[MenuSurfaces.Surface.MOUNTAIN, "wall"],
]) -> void:
	var own: Dictionary[String, bool] = {}
	for color: Color in _look().get(key) as PackedColorArray:
		own[color.to_html()] = true
	var image: Image = MenuSurfaces.new(_look()).picture(surface)
	var hits: int = 0
	for y: int in image.get_height():
		for x: int in image.get_width():
			hits += 1 if own.has(image.get_pixel(x, y).to_html()) else 0
	# The rest is mortar, moss, and stone darkened by drips.
	assert_float(hits / float(image.get_width() * image.get_height())).is_greater(0.5)

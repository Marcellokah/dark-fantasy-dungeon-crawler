extends GdUnitTestSuite
## Spec 003: the data of a zone and the textures painted from it.

const LOOKS: Array[String] = [
	"overgrown_ruins", "sunken_canals", "hungry_kitchens", "gothic_crypt", "burnt_library",
	"frozen_prison", "bone_chapel", "blind_mine", "root_heart", "white_hall",
]


func test_shipped_looks_have_no_mistakes() -> void:
	for id: String in LOOKS:
		assert_array(_load(id).problems()).is_empty()


func test_equal_looks_paint_equal_pictures() -> void:
	var look: ZoneLook = _load("gothic_crypt")
	var first: SurfacePainter = SurfacePainter.new(look)
	var second: SurfacePainter = SurfacePainter.new(look)
	assert_bool(_floor(first, look).get_data() == _floor(second, look).get_data()).is_true()
	assert_bool(first.carved_band().get_image().get_data() == second.carved_band().get_image().get_data()).is_true()
	assert_bool(first.carved_shaft().get_image().get_data() == second.carved_shaft().get_image().get_data()).is_true()
	assert_bool(first.hanging().get_image().get_data() == second.hanging().get_image().get_data()).is_true()
	assert_bool(first.dirt().get_image().get_data() == second.dirt().get_image().get_data()).is_true()


func test_floor_uses_only_the_colors_of_the_zone() -> void:
	for id: String in LOOKS:
		var look: ZoneLook = _load(id)
		var allowed: Dictionary[String, bool] = {look.mortar.to_html(): true}
		for color: Color in look.floor_tones + look.growth:
			allowed[color.to_html()] = true
		var image: Image = _floor(SurfacePainter.new(look), look)
		var strange: Dictionary[String, bool] = {}
		for y: int in image.get_height():
			for x: int in image.get_width():
				var code: String = image.get_pixel(x, y).to_html()
				if not allowed.has(code):
					strange[code] = true
		assert_array(strange.keys()).is_empty()


func test_missing_color_is_named() -> void:
	var needed: Dictionary[String, int] = {"wall": 4, "floor_tones": 4, "trim": 4, "dirt": 3, "growth": 3, "strands": 1, "leaves": 1}
	for key: String in needed:
		var look: ZoneLook = _load("bone_chapel").duplicate()
		look.set(key, (look.get(key) as PackedColorArray).slice(0, needed[key] - 1))
		assert_array(look.problems()).contains_exactly(["%s needs %d colors, has %d" % [key, needed[key], needed[key] - 1]])


func test_too_many_chandeliers_are_named() -> void:
	var look: ZoneLook = _load("bone_chapel").duplicate()
	look.chandeliers = 4
	assert_array(look.problems()).contains_exactly(["chandeliers must be 0 to 3, is 4"])


func test_wrong_carving_is_named() -> void:
	var look: ZoneLook = _load("bone_chapel").duplicate()
	look.carving = PackedStringArray(["########", "#######", "########", "########", "########", "########", "########"])
	assert_array(look.problems()).contains_exactly(["carving needs 8 rows, has 7", "carving row 2 needs 8 characters, has 7"])


func _load(id: String) -> ZoneLook:
	return load("res://assets/zones/%s.tres" % id)


func _floor(painter: SurfacePainter, look: ZoneLook) -> Image:
	return painter.masonry(look.floor_tones, Vector2i(14, 20), Vector2i(14, 30), 20, 0).get_image()


func test_empty_feature_is_named() -> void:
	var look: ZoneLook = _load("bone_chapel").duplicate()
	look.features = [null]
	assert_array(look.problems()).contains_exactly(["features has an empty entry"])


func test_flawless_zone_has_no_cracks_on_its_floor() -> void:
	var look: ZoneLook = _load("white_hall")
	var image: Image = _floor(SurfacePainter.new(look), look)
	var mortar: int = 0
	for y: int in image.get_height():
		for x: int in image.get_width():
			mortar += 1 if image.get_pixel(x, y).to_html() == look.mortar.to_html() else 0
	# Only the joints between slabs are left.
	assert_float(mortar / float(image.get_width() * image.get_height())).is_less(0.13)

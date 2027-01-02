extends GdUnitTestSuite
## Spec 007: the painted knight, his gear and the fire keep their old shapes and places.

const WORLD: String = "res://scenes/menu/menu_world.tscn"
## Measured on the unpainted menu, in meters: the box around everything that is visible.
const BOXES: Dictionary[String, AABB] = {
	"Seat1/character": AABB(Vector3(-0.7528, -0.0086, -0.9264), Vector3(1.2952, 1.6643, 1.1339)),
	"Seat1/sword": AABB(Vector3(0.2613, -0.0316, -0.7297), Vector3(0.1755, 1.2353, 0.3934)),
	"Seat1/log": AABB(Vector3(-0.8302, 0.0000, -1.3024), Vector3(1.2827, 0.5138, 1.4419)),
	"Seat2/character": AABB(Vector3(2.0576, -0.0086, -1.2545), Vector3(1.0647, 1.6643, 1.3340)),
	"Seat2/sword": AABB(Vector3(2.4351, -0.0316, -0.1802), Vector3(0.3870, 1.2353, 0.2247)),
	"Seat2/log": AABB(Vector3(2.1476, 0.0000, -1.3024), Vector3(1.2827, 0.5138, 1.4419)),
}
## Stones, logs and coals, measured the same way around the fire.
const FIRE_BOXES: Array[AABB] = [
	AABB(Vector3(-0.7635, -0.0536, -0.7452), Vector3(1.5386, 0.2672, 1.4993)),
	AABB(Vector3(-0.5344, -0.2068, -0.5344), Vector3(1.0688, 0.5955, 1.0688)),
	AABB(Vector3(-0.375, 0.0, -0.375), Vector3(0.75, 0.06, 0.75)),
]


@warning_ignore("unused_parameter")
func test_figures_keep_their_place_and_size(players: PackedStringArray, second: String, test_parameters: Array = [
	[PackedStringArray(["local"]), "sword"], [PackedStringArray(["local", "friend"]), "character"],
]) -> void:
	var party: CampfireParty = _open().get_node("Party")
	party.set_players(players)
	_assert_box(_visible_box(party.get_node("Seat1")), BOXES["Seat1/character"].merge(BOXES["Seat1/log"]))
	_assert_box(_visible_box(party.get_node("Seat2")), BOXES["Seat2/" + second].merge(BOXES["Seat2/log"]))
	for seat: CampfireSeat in [party.get_node("Seat1"), party.get_node("Seat2")]:
		_assert_box(_visible_box(seat.character, false), BOXES["%s/character" % seat.name])
		_assert_box(_visible_box(seat.waiting_sword, false), BOXES["%s/sword" % seat.name])


func test_fire_keeps_its_stones_and_logs() -> void:
	var boxes: Array[AABB] = []
	for node: Node in _open().get_node("Campfire").get_children():
		if node is MeshInstance3D and (node as MeshInstance3D).mesh is ArrayMesh:
			boxes.append((node as MeshInstance3D).get_aabb())
	assert_int(boxes.size()).is_equal(FIRE_BOXES.size())
	for i: int in mini(boxes.size(), FIRE_BOXES.size()):
		_assert_box(boxes[i], FIRE_BOXES[i])


func test_figures_and_fire_are_painted_in_character_size() -> void:
	var world: Node = _open()
	var surfaces: MenuSurfaces = MenuSurfaces.shared(world.get_node("Backdrop").look)
	var used: Dictionary[Texture2D, bool] = {}
	for group: String in ["Party", "Campfire"]:
		for node: Node in world.get_node(group).find_children("*", "MeshInstance3D", true, false):
			var instance: MeshInstance3D = node
			# The flames are flat quads with their own shader.
			if not instance.mesh is ArrayMesh:
				continue
			var material: StandardMaterial3D = instance.get_active_material(0) as StandardMaterial3D
			assert_object(material).override_failure_message("%s is not painted" % world.get_path_to(instance)).is_not_null()
			if material == null:
				continue
			assert_int(material.texture_filter).is_equal(BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS)
			assert_float(_density(instance, material.albedo_texture)).is_equal_approx(32.0, 0.1)
			used[material.albedo_texture] = true
	# The backdrop painted these already: nothing is painted twice.
	var expected: Array[Texture2D] = []
	for surface: MenuSurfaces.Surface in [MenuSurfaces.Surface.FAR_STONE, MenuSurfaces.Surface.WOOD, MenuSurfaces.Surface.STEEL, MenuSurfaces.Surface.CLOTH, MenuSurfaces.Surface.LEATHER, MenuSurfaces.Surface.GOLD]:
		expected.append(surfaces.texture(surface))
	assert_array(used.keys()).contains_exactly_in_any_order(expected)
	assert_array(used.keys()).contains_same_exactly_in_any_order(expected)


func test_coals_glow() -> void:
	var glowing: int = 0
	for node: Node in _open().get_node("Campfire").get_children():
		var material: StandardMaterial3D = null
		if node is MeshInstance3D:
			material = (node as MeshInstance3D).get_active_material(0) as StandardMaterial3D
		if material != null and material.emission_enabled:
			glowing += 1
			assert_float(material.emission_energy_multiplier).is_greater(1.0)
			assert_float(material.emission.r).is_greater(material.emission.b * 4.0)
	assert_int(glowing).is_equal(1)


func _open() -> Node:
	var world: Node = auto_free((load(WORLD) as PackedScene).instantiate())
	add_child(world)
	return world


func _visible_box(root: Node3D, only_visible: bool = true) -> AABB:
	var box: AABB = AABB()
	var found: bool = false
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var instance: MeshInstance3D = node
		if only_visible and not instance.is_visible_in_tree():
			continue
		# The corners themselves: a box around a turned box would depend on how the figure is split into meshes.
		for corner: Vector3 in instance.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
			var at: Vector3 = instance.global_transform * corner
			box = box.expand(at) if found else AABB(at, Vector3.ZERO)
			found = true
	return box


func _assert_box(box: AABB, expected: AABB) -> void:
	assert_vector(box.position).is_equal_approx(expected.position, Vector3.ONE * 0.01)
	assert_vector(box.size).is_equal_approx(expected.size, Vector3.ONE * 0.01)


## Texels per meter on the first triangle.
func _density(instance: MeshInstance3D, texture: Texture2D) -> float:
	var arrays: Array = instance.mesh.surface_get_arrays(0)
	var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	return ((uvs[1] - uvs[0]) * texture.get_size()).length() / corners[0].distance_to(corners[1])

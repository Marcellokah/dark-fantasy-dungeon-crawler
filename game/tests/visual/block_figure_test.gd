extends GdUnitTestSuite
## A small figure with an arm: a block of 0.2 m around the hips and a hanging one of 0.1 x 0.4 x 0.1 m.

var _figure: BlockFigure


func before_test() -> void:
	_figure = auto_free(BlockFigure.new())
	add_child(_figure)
	_figure.add_joint(&"hips", Vector3(0, 1, 0))
	_figure.add_joint(&"arm", Vector3(0.1, 0, 0), &"hips")
	var texture: Texture2D = ImageTexture.create_from_image(Image.create_empty(8, 8, false, Image.FORMAT_RGB8))
	_figure.add_paint(&"steel", texture, 0.5)
	_figure.add_paint(&"cloth", texture)
	_figure.add_block(&"hips", &"cloth", Vector3.ONE * 0.2, Vector3.ZERO)
	_figure.add_block(&"arm", &"steel", Vector3(0.1, 0.4, 0.1), Vector3(0, -0.2, 0))
	_figure.add_block(&"arm", &"steel", Vector3.ONE * 0.1, Vector3.ZERO)
	_figure.merge_blocks()


func test_blocks_of_one_paint_become_one_mesh() -> void:
	var meshes: Array[Node] = _figure.joint_node(&"arm").get_children()
	assert_int(meshes.size()).is_equal(1)
	assert_int(_figure.joint_node(&"hips").get_child_count()).is_equal(2)
	var mesh: Mesh = (meshes[0] as MeshInstance3D).mesh
	assert_float((mesh.surface_get_material(0) as StandardMaterial3D).roughness).is_equal_approx(0.5, 0.001)


func test_the_lowest_point_follows_the_pose(pose: Dictionary, expected: float, test_parameters: Array = [
	[{}, 0.6], [{&"shift": Vector3(0, 0.1, 0)}, 0.7],
	# Raised forward, only the block of the hips is left below.
	[{&"arm": Vector3(90, 0, 0)}, 0.9],
	# The hips carry the arm, which now points up.
	[{&"hips": Vector3(180, 0, 0)}, 0.9],
	# Exact corners: 0.4 down and 0.05 aside, turned by 45 degrees.
	[{&"arm": Vector3(45, 0, 0)}, 1.0 - 0.45 * sqrt(0.5)],
]) -> void:
	var typed: Dictionary[StringName, Vector3] = {}
	typed.assign(pose)
	assert_float(_figure.lowest_point(typed)).is_equal_approx(expected, 0.001)


func test_the_lowest_point_can_leave_out_a_joint() -> void:
	assert_float(_figure.lowest_point({}, [&"arm"])).is_equal_approx(0.9, 0.001)


func test_joint_places_match_the_nodes() -> void:
	var pose: Dictionary[StringName, Vector3] = {
		&"shift": Vector3(0.1, 0.2, 0.3), &"hips": Vector3(20, 50, -30), &"arm": Vector3(70, -10, 15),
	}
	_figure.show_pose(pose)
	for joint: StringName in [&"hips", &"arm"]:
		assert_bool(_figure.joint_places(pose)[joint].is_equal_approx(_figure.joint_node(joint).global_transform)).is_true()


func test_settles_the_same_at_any_frame_rate() -> void:
	var goal: Dictionary[StringName, Vector3] = {&"arm": Vector3(90, 0, 0)}
	_figure.settle(goal, 10.0, 0.1)
	var once: Vector3 = _figure.shown_pose()[&"arm"]
	assert_float(once.x).is_equal_approx(90.0 * (1.0 - exp(-1.0)), 0.01)
	_figure.show_pose({})
	for i: int in 10:
		_figure.settle(goal, 10.0, 0.01)
	assert_vector(_figure.shown_pose()[&"arm"]).is_equal_approx(once, Vector3.ONE * 0.01)

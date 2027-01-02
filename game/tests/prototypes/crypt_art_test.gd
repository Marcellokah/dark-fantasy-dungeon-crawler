extends GdUnitTestSuite
## Every art direction must build, and its surfaces must face the player.


func after_test() -> void:
	CryptLook.current = CryptLook.Look.UMBER


func test_every_look_builds_the_hall_with_the_same_torches() -> void:
	var torches: Array[int] = []
	for look: int in CryptLook.NAMES.size():
		CryptLook.current = look as CryptLook.Look
		var stage: Node3D = auto_free(Node3D.new())
		add_child(stage)
		CryptStage.build(stage)
		torches.append(stage.find_children("*", "OmniLight3D", true, false).size())
		assert_int(stage.find_children("*", "StaticBody3D", true, false).size()).is_greater(10)
	assert_array(torches).is_equal([torches[0], torches[0], torches[0], torches[0]])


func test_cycling_returns_to_the_first_look() -> void:
	var first: CryptLook.Look = CryptLook.current
	for i: int in CryptLook.NAMES.size():
		CryptLook.cycle()
	assert_int(CryptLook.current).is_equal(first)


func test_painted_faces_point_outwards() -> void:
	var batch: PaintedBatch = PaintedBatch.new(CryptLook.new().dirt())
	batch.box(Vector3(1, 2, 3), Vector3.ZERO)
	var instance: MeshInstance3D = auto_free(batch.build())
	var arrays: Array = instance.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	assert_int(points.size()).is_equal(36)
	for i: int in range(0, points.size(), 3):
		# Clockwise triangles are front faces in Godot.
		var front: Vector3 = (points[i + 2] - points[i]).cross(points[i + 1] - points[i])
		assert_float(front.dot(points[i] + points[i + 1] + points[i + 2])).is_greater(0.0)


func test_floor_paint_uses_only_palette_tones() -> void:
	for look: CryptLook.Look in [CryptLook.Look.UMBER, CryptLook.Look.ASH, CryptLook.Look.BONE]:
		CryptLook.current = look
		var image: Image = CryptLook.new().masonry(&"floor", Vector2i(14, 20), Vector2i(14, 30), 20, 0).get_image()
		var colors: Dictionary[Color, bool] = {}
		for y: int in image.get_height():
			for x: int in image.get_width():
				colors[image.get_pixel(x, y)] = true
		assert_int(colors.size()).is_between(5, 8)

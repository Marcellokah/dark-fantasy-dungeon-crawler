extends GdUnitTestSuite
## Painted blocks must face outwards and keep the texture continuous.


func test_faces_point_outwards() -> void:
	var arrays: Array = _box(Vector3.ZERO)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	assert_int(points.size()).is_equal(36)
	for i: int in range(0, points.size(), 3):
		# Clockwise triangles are front faces in Godot.
		var front: Vector3 = (points[i + 2] - points[i]).cross(points[i + 1] - points[i])
		assert_float(front.dot(points[i] + points[i + 1] + points[i + 2])).is_greater(0.0)


func test_texture_runs_on_across_neighbouring_blocks() -> void:
	var texels: Dictionary[Vector3, Vector2] = {}
	var shared: int = 0
	for x: float in [0.0, 1.0]:
		var arrays: Array = _box(Vector3(x, 0, 0))
		for i: int in (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			# Stored normals are compressed, so they are only nearly exact.
			if (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array)[i].dot(Vector3.BACK) < 0.99:
				continue
			var at: Vector3 = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)[i]
			var texel: Vector2 = (arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array)[i]
			if x == 1.0 and texels.has(at):
				shared += 1
				assert_vector(texel).is_equal_approx(texels[at], Vector2.ONE * 0.001)
			texels[at] = texel
	assert_int(shared).is_greater(0)


func _box(at: Vector3) -> Array:
	var builder: PaintedMeshBuilder = PaintedMeshBuilder.new(ImageTexture.create_from_image(Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)))
	builder.box(Vector3.ONE, at)
	var instance: MeshInstance3D = auto_free(builder.build())
	return instance.mesh.surface_get_arrays(0)

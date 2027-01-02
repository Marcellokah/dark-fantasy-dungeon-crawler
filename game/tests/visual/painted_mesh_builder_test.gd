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


func test_unturned_block_equals_a_plain_one() -> void:
	var plain: PaintedMeshBuilder = PaintedMeshBuilder.new(_texture())
	plain.box(Vector3(1, 2, 3), Vector3(4, 5, 6), 0.8)
	var turned: PaintedMeshBuilder = PaintedMeshBuilder.new(_texture())
	turned.turned_box(Vector3(1, 2, 3), Transform3D(Basis.IDENTITY, Vector3(4, 5, 6)), 0.8)
	assert_array(_arrays(turned)).is_equal(_arrays(plain))


@warning_ignore("unused_parameter")
func test_turned_block_has_right_shape_and_texel_size(scale: float, density: float, test_parameters: Array = [
	[1.0, 16.0], [1.4, 16.0], [1.0, 32.0],
]) -> void:
	var at: Transform3D = Transform3D(Basis.from_euler(Vector3(0.4, 1.1, -0.3)).scaled(Vector3.ONE * scale), Vector3(3, -2, 5))
	var size: Vector3 = Vector3(1.0, 2.0, 0.5)
	var builder: PaintedMeshBuilder = PaintedMeshBuilder.new(_texture(), density)
	builder.turned_box(size, at)
	var arrays: Array = _arrays(builder)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	assert_int(points.size()).is_equal(36)
	for i: int in points.size():
		var local: Vector3 = (at.affine_inverse() * points[i]).abs()
		assert_vector(local).is_equal_approx(size * 0.5, Vector3.ONE * 0.001)
	for i: int in range(0, points.size(), 3):
		var front: Vector3 = (points[i + 2] - points[i]).cross(points[i + 1] - points[i])
		var middle: Vector3 = (points[i] + points[i + 1] + points[i + 2]) / 3.0
		assert_float(front.dot(middle - at.origin)).is_greater(0.0)
		assert_float((arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array)[i].dot(front.normalized())).is_greater(0.99)
		for next: int in [1, 2]:
			# Texels on the 32 texel wide texture per meter in the world.
			var texels: float = (uvs[i + next] - uvs[i]).length() * 32.0
			assert_float(texels).is_equal_approx(points[i + next].distance_to(points[i]) * density, 0.01)


func test_texture_runs_on_across_blocks_turned_the_same_way() -> void:
	var turn: Basis = Basis(Vector3.UP, 0.7)
	var builder: PaintedMeshBuilder = PaintedMeshBuilder.new(_texture())
	for x: float in [0.0, 1.0]:
		builder.turned_box(Vector3.ONE, Transform3D(turn, turn * Vector3(x, 0, 0)))
	var arrays: Array = _arrays(builder)
	var shared: int = 0
	for i: int in 36:
		for j: int in range(36, 72):
			var same_side: bool = (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array)[i].dot((arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array)[j]) > 0.99
			if same_side and (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)[i].distance_to((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)[j]) < 0.001:
				shared += 1
				assert_vector((arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array)[i]).is_equal_approx((arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array)[j], Vector2.ONE * 0.001)
	assert_int(shared).is_greater(0)


func test_fitted_texture_starts_at_the_corner_of_a_turned_face() -> void:
	var builder: PaintedMeshBuilder = PaintedMeshBuilder.new(_texture())
	builder.turned_box(Vector3.ONE, Transform3D(Basis(Vector3.UP, 0.7), Vector3(9, 9, 9)), 1.0, true)
	for uv: Vector2 in _arrays(builder)[Mesh.ARRAY_TEX_UV] as PackedVector2Array:
		assert_bool(uv.is_equal_approx(uv.clamp(Vector2.ZERO, Vector2.ONE * 0.5))).is_true()


func _texture() -> ImageTexture:
	return ImageTexture.create_from_image(Image.create_empty(32, 32, false, Image.FORMAT_RGBA8))


func _arrays(builder: PaintedMeshBuilder) -> Array:
	return (auto_free(builder.build()) as MeshInstance3D).mesh.surface_get_arrays(0)

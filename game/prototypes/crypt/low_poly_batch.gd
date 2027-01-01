class_name LowPolyBatch
extends RefCounted
## Merges primitives into one flat-shaded mesh with vertex colors.

var _vertices: PackedVector3Array = []
var _normals: PackedVector3Array = []
var _colors: PackedColorArray = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(random_seed: int = 1) -> void:
	_rng.seed = random_seed


func box(size: Vector3, at: Transform3D, color: Color, jitter: float = 0.0) -> void:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	_add(mesh, at, color, jitter)


func prism(top: float, bottom: float, height: float, sides: int, at: Transform3D, color: Color, jitter: float = 0.0) -> void:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	_add(mesh, at, color, jitter)


func rock(radius: float, at: Transform3D, color: Color, jitter: float = 0.0) -> void:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 7
	mesh.rings = 4
	_add(mesh, at, color, jitter)


func build(roughness: float = 0.9, metallic: float = 0.0, glow: float = 0.0) -> MeshInstance3D:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = roughness
	material.metallic = metallic
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = _colors[0]
		material.emission_energy_multiplier = glow
	mesh.surface_set_material(0, material)
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	return instance


func _add(mesh: PrimitiveMesh, at: Transform3D, color: Color, jitter: float) -> void:
	var source: Array = mesh.get_mesh_arrays()
	var points: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = source[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = source[Mesh.ARRAY_INDEX]
	# Vertices that share a position must move together, or the surface tears.
	var moved: Dictionary[Vector3i, Vector3] = {}
	for i: int in range(0, indices.size(), 3):
		var corner: Array[Vector3] = []
		for k: int in 3:
			var point: Vector3 = points[indices[i + k]]
			var key: Vector3i = Vector3i((point * 1000.0).round())
			if not moved.has(key):
				moved[key] = at * (point + Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * jitter)
			corner.append(moved[key])
		var normal: Vector3 = (corner[1] - corner[0]).cross(corner[2] - corner[0])
		if normal.length_squared() < 1e-12:
			continue
		normal = normal.normalized()
		if normal.dot(at.basis * normals[indices[i]]) < 0.0:
			normal = -normal
		var shade: Color = color * _rng.randf_range(0.88, 1.1)
		shade.a = 1.0
		for point: Vector3 in corner:
			_vertices.append(point)
			_normals.append(normal)
			_colors.append(shade)

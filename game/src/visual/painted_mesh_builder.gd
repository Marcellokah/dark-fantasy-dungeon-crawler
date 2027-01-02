class_name PaintedMeshBuilder
extends RefCounted
## Merges blocks that share one painted texture. The texture runs across
## neighbouring blocks, so a wall reads as one old surface instead of separate clean cubes.

const WORLD_DENSITY: float = 16.0
const CHARACTER_DENSITY: float = 32.0

var _texture: Texture2D
var _density: float
var _vertices: PackedVector3Array = []
var _normals: PackedVector3Array = []
var _colors: PackedColorArray = []
var _uvs: PackedVector2Array = []


## density is the number of texels per meter.
func _init(texture: Texture2D, density: float = WORLD_DENSITY) -> void:
	_texture = texture
	_density = density


func texture() -> Texture2D:
	return _texture


func is_empty() -> bool:
	return _vertices.is_empty()


## fitted starts the texture at the corner of each face, for carved pieces.
func box(size: Vector3, center: Vector3, light: float = 1.0, fitted: bool = false) -> void:
	for axis: int in 3:
		for direction: float in [-1.0, 1.0]:
			var normal: Vector3 = Vector3.ZERO
			normal[axis] = direction
			var down: Vector3 = Vector3.DOWN if axis != 1 else Vector3.BACK
			face(center + normal * size * 0.5, normal, down, Vector2(absf(normal.cross(down).dot(size)), absf(down.dot(size))), light, fitted)


## Block with any rotation and scale, but not skewed: it always stays a box. Blocks turned the same way share one running texture.
func turned_box(size: Vector3, at: Transform3D, light: float = 1.0, fitted: bool = false) -> void:
	var turn: Basis = at.basis.orthonormalized()
	# Scale makes the block bigger, never its texels.
	var scaled: Vector3 = size * at.basis.get_scale().abs()
	for axis: int in 3:
		for direction: float in [-1.0, 1.0]:
			var normal: Vector3 = Vector3.ZERO
			normal[axis] = direction
			var down: Vector3 = Vector3.DOWN if axis != 1 else Vector3.BACK
			var area: Vector2 = Vector2(absf(normal.cross(down).dot(scaled)), absf(down.dot(scaled)))
			face(at.origin + turn * (normal * scaled * 0.5), turn * normal, turn * down, area, light, fitted)


## Uneven stone. Its sizes come from the given random numbers.
func chunk(size: float, at: Transform3D, sizes: RandomNumberGenerator, light: float = 1.0) -> void:
	turned_box(Vector3(size, size * sizes.randf_range(0.6, 0.9), size * sizes.randf_range(0.7, 1.1)), at, light)
	# The six draws of BlockMeshBuilder, one per face. Without them every stone of the menu would change its shape.
	for side: int in 6:
		sizes.randi()


func face(center: Vector3, normal: Vector3, down: Vector3, size: Vector2, light: float = 1.0, fitted: bool = false) -> void:
	var right: Vector3 = normal.cross(down)
	var scale: Vector2 = Vector2.ONE * _density / _texture.get_size()
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 1), Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)]:
		var at: Vector3 = center + right * size.x * (corner.x - 0.5) + down * size.y * (corner.y - 0.5)
		_vertices.append(at)
		_normals.append(normal)
		_colors.append(Color(light, light, light))
		_uvs.append((corner * size if fitted else Vector2(at.dot(right), at.dot(down))) * scale)


func build(roughness: float = 1.0, see_through: bool = false) -> MeshInstance3D:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_texture = _texture
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	material.vertex_color_use_as_albedo = true
	material.roughness = roughness
	material.metallic_specular = 0.5 * (1.0 - roughness) + 0.05
	if see_through:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, material)
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	return instance

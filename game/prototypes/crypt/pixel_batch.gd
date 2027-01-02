class_name PixelBatch
extends RefCounted
## Merges blocks into one mesh whose faces carry pixel art texture coordinates.

const SURFACE: Shader = preload("res://prototypes/crypt/pixel_surface.gdshader")
const WORLD_DENSITY: float = 16.0
const CHARACTER_DENSITY: float = 32.0

var _density: float
var _vertices: PackedVector3Array = []
var _normals: PackedVector3Array = []
var _colors: PackedColorArray = []
var _texels: PackedVector2Array = []
var _face_sizes: PackedVector2Array = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


## density is the number of texels per meter.
func _init(random_seed: int = 1, density: float = WORLD_DENSITY) -> void:
	_rng.seed = random_seed
	_density = density


func box(size: Vector3, at: Transform3D, color: Color) -> void:
	for axis: int in 3:
		for direction: float in [-1.0, 1.0]:
			var normal: Vector3 = Vector3.ZERO
			normal[axis] = direction
			# Side faces run top to bottom, so the light rim is always on top.
			var down: Vector3 = Vector3.DOWN if axis != 1 else Vector3.BACK
			_face(size, at, normal, normal.cross(down), down, color)


## Square column that gets narrower in steps when top and bottom differ a lot.
func column(top: float, bottom: float, height: float, at: Transform3D, color: Color) -> void:
	var steps: int = 1 if absf(top - bottom) < 0.1 else 3
	for i: int in steps:
		var width: float = lerpf(bottom, top, (i + 0.5) / steps)
		var offset: Vector3 = Vector3(0, height * ((i + 0.5) / steps - 0.5), 0)
		box(Vector3(width, height / steps, width), at * Transform3D(Basis.IDENTITY, offset), color)


func chunk(size: float, at: Transform3D, color: Color) -> void:
	box(Vector3(size, size * _rng.randf_range(0.6, 0.9), size * _rng.randf_range(0.7, 1.1)), at, color)


func build(roughness: float = 0.9, metallic: float = 0.0, glow: float = 0.0, moss: float = 0.0) -> MeshInstance3D:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _texels
	arrays[Mesh.ARRAY_TEX_UV2] = _face_sizes
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SURFACE
	material.set_shader_parameter(&"roughness_base", roughness)
	material.set_shader_parameter(&"metallic_base", metallic)
	material.set_shader_parameter(&"glow", glow)
	material.set_shader_parameter(&"moss", moss)
	material.set_shader_parameter(&"grain", 1.0 if _density < CHARACTER_DENSITY else 0.4)
	if CryptLook.painted():
		material.set_shader_parameter(&"painted", 1.0)
		var tint: Color = CryptLook.color(&"tint")
		material.set_shader_parameter(&"tint", Vector3(tint.r, tint.g, tint.b))
	mesh.surface_set_material(0, material)
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	return instance


func _face(size: Vector3, at: Transform3D, normal: Vector3, right: Vector3, down: Vector3, color: Color) -> void:
	var width: float = absf(right.dot(size))
	var height: float = absf(down.dot(size))
	# Whole texels only, so no face ends in a cut pixel.
	var texels: Vector2 = Vector2(maxf(roundf(width * _density), 1.0), maxf(roundf(height * _density), 1.0))
	var center: Vector3 = normal * size * 0.5
	var world_normal: Vector3 = (at.basis * normal).normalized()
	var tint: Color = Color(color, _rng.randi_range(0, 255) / 255.0)
	# Godot treats clockwise triangles as front faces.
	var corners: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]
	if right.cross(down).dot(normal) > 0.0:
		corners.reverse()
	for corner: Vector2 in corners:
		_vertices.append(at * (center + right * width * (corner.x - 0.5) + down * height * (corner.y - 0.5)))
		_normals.append(world_normal)
		_colors.append(tint)
		_texels.append(corner * texels)
		_face_sizes.append(texels)

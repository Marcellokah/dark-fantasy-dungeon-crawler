class_name ParticleCloud
extends GPUParticles3D
## Particles in the style of the game: glowing cubes, or blocky puffs of smoke and steam.

const SPARK: Shader = preload("res://src/visual/spark.gdshader")
## How far swirling air can carry a particle in a second, in metres. Measured.
const SWIRL_REACH: float = 0.7
const PUFF: Shader = preload("res://src/visual/puff.gdshader")

var _motion: ParticleProcessMaterial = ParticleProcessMaterial.new()


## Cubes that glow and burn away. Area is the full size of the box they start in.
static func sparks(color: Color, glow: float, cube_size: Vector3, count: int, seconds: float, area: Vector3) -> ParticleCloud:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SPARK
	material.set_shader_parameter(&"color", color)
	material.set_shader_parameter(&"glow", glow)
	var cube: BoxMesh = BoxMesh.new()
	cube.size = cube_size
	cube.material = material
	var cloud: ParticleCloud = ParticleCloud.new()
	cloud._prepare(cube, count, seconds, area)
	cloud._motion.scale_min = 0.5
	cloud._motion.scale_curve = _curve([Vector2(0, 0.2), Vector2(0.1, 1), Vector2(0.7, 0.9), Vector2(1, 0)])
	return cloud


## Soft clouds that grow and fade.
static func puffs(color: Color, opacity: float, width: float, count: int, seconds: float, area: Vector3) -> ParticleCloud:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = PUFF
	material.set_shader_parameter(&"color", color)
	material.set_shader_parameter(&"opacity", opacity)
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * width
	quad.material = material
	var cloud: ParticleCloud = ParticleCloud.new()
	cloud._prepare(quad, count, seconds, area)
	cloud._motion.scale_min = 0.7
	cloud._motion.scale_max = 1.3
	cloud._motion.scale_curve = _curve([Vector2(0, 0.35), Vector2(1, 1)])
	var fade: Gradient = Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 0.6, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)])
	var ramp: GradientTexture1D = GradientTexture1D.new()
	ramp.gradient = fade
	cloud._motion.color_ramp = ramp
	return cloud


## How the particles fly. Turbulence makes them swirl, 0 keeps them straight.
func fly(direction: Vector3, speed: float, spread: float, pull: Vector3 = Vector3.ZERO, turbulence: float = 0.0) -> ParticleCloud:
	_motion.direction = direction
	_motion.spread = spread
	_motion.initial_velocity_min = speed * 0.5
	_motion.initial_velocity_max = speed
	_motion.gravity = pull
	if turbulence > 0.0:
		_motion.turbulence_enabled = true
		_motion.turbulence_noise_strength = turbulence
		_motion.turbulence_noise_scale = 3.0
		_motion.turbulence_influence_min = 0.05
		_motion.turbulence_influence_max = 0.2
	# Everything the particles can reach, so the engine never hides them too early.
	var way: float = speed * lifetime + 0.5 * pull.length() * lifetime * lifetime + 1.0
	if turbulence > 0.0:
		way += SWIRL_REACH * lifetime
	var reach: Vector3 = _motion.emission_box_extents + Vector3.ONE * way
	visibility_aabb = AABB(-reach, reach * 2.0)
	return self


func _prepare(mesh: Mesh, count: int, seconds: float, area: Vector3) -> void:
	amount = count
	lifetime = seconds
	preprocess = seconds
	draw_pass_1 = mesh
	process_material = _motion
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_motion.emission_box_extents = area * 0.5


static func _curve(points: Array[Vector2]) -> CurveTexture:
	var curve: Curve = Curve.new()
	for point: Vector2 in points:
		curve.add_point(point)
	var texture: CurveTexture = CurveTexture.new()
	texture.curve = curve
	return texture

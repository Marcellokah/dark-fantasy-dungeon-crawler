class_name Campfire
extends Node3D
## Burning logs in a stone ring, with flickering light, sparks and smoke.

@export var light_energy: float = 5.0
@export var flicker: float = 1.6

var _light: OmniLight3D = OmniLight3D.new()
var _noise: FastNoiseLite = FastNoiseLite.new()
var _clock: float = 0.0


func _ready() -> void:
	_noise.frequency = 0.9
	_build_logs()
	_build_flames()
	_build_particles()
	_light.light_color = Color("ff9146")
	_light.omni_range = 11.0
	_light.omni_attenuation = 1.3
	_light.shadow_enabled = true
	_light.shadow_bias = 0.04
	_light.light_volumetric_fog_energy = 1.5
	add_child(_light)


func _process(delta: float) -> void:
	_clock += delta
	_light.light_energy = light_energy + _noise.get_noise_2d(_clock * 6.0, 0.0) * flicker
	# A wandering light makes every shadow move.
	_light.position = Vector3(_noise.get_noise_2d(_clock * 2.5, 40.0) * 0.14, 0.72 + _noise.get_noise_2d(_clock * 3.0, 80.0) * 0.1, _noise.get_noise_2d(_clock * 2.5, 120.0) * 0.14)


func _build_logs() -> void:
	var stones: BlockMeshBuilder = BlockMeshBuilder.new(21)
	for i: int in 10:
		var turn: Basis = Basis(Vector3.UP, TAU * i / 10.0)
		stones.chunk(0.3, Transform3D(turn, turn * Vector3(0, 0.08, 0.62)), Color("55545a").darkened(0.12 * (i % 3)))
	add_child(stones.build())
	var logs: BlockMeshBuilder = BlockMeshBuilder.new(22)
	for i: int in 4:
		var lean: Basis = Basis(Vector3.UP, TAU * i / 4.0 + 0.4) * Basis(Vector3.RIGHT, 0.6)
		logs.box(Vector3(0.14, 0.14, 0.85), Transform3D(lean, lean * Vector3(0, 0.05, 0.16) + Vector3(0, 0.14, 0)), Color("2c1c13"))
	add_child(logs.build())
	var coals: BlockMeshBuilder = BlockMeshBuilder.new(23)
	coals.box(Vector3(0.75, 0.06, 0.75), Transform3D(Basis.IDENTITY, Vector3(0, 0.03, 0)), Color("b8360c"))
	var glow: MeshInstance3D = coals.build(1.0, 0.0, 2.5)
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glow)


func _build_flames() -> void:
	var texture: NoiseTexture2D = NoiseTexture2D.new()
	texture.width = 128
	texture.height = 128
	texture.seamless = true
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.frequency = 0.035
	texture.noise = noise
	var sizes: Array[Vector2] = [Vector2(0.95, 1.4), Vector2(0.65, 0.95), Vector2(0.6, 0.8)]
	var places: Array[Vector3] = [Vector3(0, 0, 0), Vector3(-0.2, 0, 0.14), Vector3(0.22, 0, 0.1)]
	for i: int in sizes.size():
		var quad: QuadMesh = QuadMesh.new()
		quad.size = sizes[i]
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = preload("res://src/visual/pixel_flame.gdshader")
		material.set_shader_parameter(&"texels", (sizes[i] * 24.0).round())
		material.set_shader_parameter(&"seed", i * 0.37)
		material.set_shader_parameter(&"noise", texture)
		quad.material = material
		var flame: MeshInstance3D = MeshInstance3D.new()
		flame.mesh = quad
		flame.position = places[i] + Vector3(0, sizes[i].y * 0.5 + 0.08, 0)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(flame)


func _build_particles() -> void:
	var sparks: GPUParticles3D = _particles(36, 2.8, 0.03, _fade(Color(1.0, 0.5, 0.12), Color(0.8, 0.12, 0.02, 0.0)), 3.0)
	var motion: ParticleProcessMaterial = sparks.process_material
	motion.initial_velocity_min = 0.7
	motion.initial_velocity_max = 1.9
	motion.spread = 16.0
	motion.turbulence_enabled = true
	motion.turbulence_noise_strength = 1.4
	motion.turbulence_noise_scale = 2.5
	var smoke: GPUParticles3D = _particles(40, 5.5, 0.14, _fade(Color(0.16, 0.15, 0.16, 0.08), Color(0.1, 0.11, 0.14, 0.0)), 1.0)
	smoke.position.y = 1.15
	motion = smoke.process_material
	motion.initial_velocity_min = 0.45
	motion.initial_velocity_max = 0.8
	motion.spread = 9.0
	motion.scale_min = 0.6
	motion.scale_max = 2.0
	motion.angle_max = 90.0


func _particles(amount: int, lifetime: float, size: float, colors: GradientTexture1D, energy: float) -> GPUParticles3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.albedo_color = Color(energy, energy, energy)
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(size, size)
	quad.material = material
	var motion: ParticleProcessMaterial = ParticleProcessMaterial.new()
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	motion.emission_sphere_radius = 0.22
	motion.direction = Vector3.UP
	motion.gravity = Vector3(0.12, 0.15, -0.05)
	motion.color_ramp = colors
	var node: GPUParticles3D = GPUParticles3D.new()
	node.amount = amount
	node.lifetime = lifetime
	node.preprocess = lifetime
	node.process_material = motion
	node.draw_pass_1 = quad
	node.position.y = 0.5
	node.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 9, 6))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _fade(from: Color, to: Color) -> GradientTexture1D:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, from)
	gradient.set_color(1, to)
	var texture: GradientTexture1D = GradientTexture1D.new()
	texture.gradient = gradient
	return texture

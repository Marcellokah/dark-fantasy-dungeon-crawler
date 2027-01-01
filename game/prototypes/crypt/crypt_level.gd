class_name CryptLevel
extends Node3D
## Builds the crypt: geometry, collision, torches, fog and the cold light at the far end.

const HALF_WIDTH: float = 7.0
const NEAR: float = 19.0
const FAR: float = -21.0
const WALL_HEIGHT: float = 6.5
const STONE: Color = Color("4b4a50")

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _torches: Array[OmniLight3D] = []
var _noise: FastNoiseLite = FastNoiseLite.new()
var _clock: float = 0.0


func _ready() -> void:
	_rng.seed = 7
	_noise.frequency = 0.9
	_build_environment()
	_build_floor()
	_build_walls()
	_build_pillars()
	_build_props()
	_build_altar()
	_build_dust()


func _process(delta: float) -> void:
	_clock += delta
	for i: int in _torches.size():
		var flicker: float = _noise.get_noise_2d(_clock * 6.0, i * 40.0)
		_torches[i].light_energy = 3.4 + flicker * 1.5


func _build_environment() -> void:
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("020205")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("3c4a6b")
	env.ambient_light_energy = 0.28
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.25
	env.ssao_enabled = true
	env.ssao_intensity = 2.5
	env.ssil_enabled = true
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.05
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.028
	env.volumetric_fog_albedo = Color("8d93a8")
	env.volumetric_fog_anisotropy = 0.45
	env.volumetric_fog_length = 45.0
	env.volumetric_fog_ambient_inject = 0.15
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 0.92
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = env
	add_child(world)

	var moon: SpotLight3D = SpotLight3D.new()
	moon.light_color = Color("7fa4ff")
	moon.light_energy = 22.0
	moon.light_volumetric_fog_energy = 2.2
	moon.spot_range = 24.0
	moon.spot_angle = 24.0
	moon.shadow_enabled = true
	moon.position = Vector3(3.5, 13.0, FAR + 3.0)
	add_child(moon)
	moon.look_at(Vector3(-0.5, 0, FAR + 8.5))


func _build_floor() -> void:
	var tiles: LowPolyBatch = LowPolyBatch.new(11)
	var size: float = 1.4
	for x: int in int(HALF_WIDTH * 2.0 / size) + 1:
		for z: int in int((NEAR - FAR) / size) + 1:
			var at: Vector3 = Vector3(-HALF_WIDTH + x * size, -0.15 + _rng.randf_range(-0.03, 0.02), FAR + z * size)
			var turn: Basis = Basis.from_euler(Vector3(_rng.randf_range(-0.012, 0.012), _rng.randf_range(-0.02, 0.02), _rng.randf_range(-0.012, 0.012)))
			tiles.box(Vector3(size - 0.05, 0.3, size - 0.05), Transform3D(turn, at), STONE * _rng.randf_range(0.6, 0.85), 0.012)
	add_child(tiles.build(0.62))
	_collider(Vector3(40, 1, 60), Vector3(0, -0.5, 0))


func _build_walls() -> void:
	var stones: LowPolyBatch = LowPolyBatch.new(12)
	for side: int in [-1, 1]:
		for row: int in 7:
			var z: float = FAR - 0.5 * (row % 2)
			while z < NEAR + 1.0:
				var length: float = _rng.randf_range(1.3, 2.2)
				var inset: float = _rng.randf_range(-0.07, 0.07)
				stones.box(Vector3(0.8, 0.9, length - 0.05), _at(side * (HALF_WIDTH + 0.7) + inset, 0.45 + row * 0.93, z + length * 0.5), STONE * _rng.randf_range(0.55, 0.9), 0.03)
				z += length
		_collider(Vector3(1, 12, NEAR - FAR + 4.0), Vector3(side * (HALF_WIDTH + 0.8), 5, (NEAR + FAR) * 0.5))
	for z: float in [NEAR + 0.6, FAR - 0.6]:
		for row: int in 7:
			var x: float = -HALF_WIDTH - 0.5 * (row % 2)
			while x < HALF_WIDTH + 0.5:
				var length: float = _rng.randf_range(1.3, 2.2)
				stones.box(Vector3(length - 0.05, 0.9, 0.8), _at(x + length * 0.5, 0.45 + row * 0.93, z + _rng.randf_range(-0.07, 0.07)), STONE * _rng.randf_range(0.55, 0.9), 0.03)
				x += length
		_collider(Vector3(20, 12, 1), Vector3(0, 5, z))
	add_child(stones.build(0.88))


func _build_pillars() -> void:
	var stone: LowPolyBatch = LowPolyBatch.new(13)
	var z: float = NEAR - 5.0
	var index: int = 0
	while z > FAR + 7.0:
		for side: int in [-1, 1]:
			var x: float = side * 4.3
			stone.prism(0.72, 0.85, 0.5, 8, _at(x, 0.25, z), STONE * 0.85, 0.03)
			for part: int in 4:
				stone.prism(0.5, 0.53, 1.12, 8, Transform3D(Basis(Vector3.UP, part * 0.3), Vector3(x, 1.05 + part * 1.12, z)), STONE * _rng.randf_range(0.75, 0.95), 0.025)
			stone.prism(0.9, 0.5, 0.55, 8, _at(x, 5.2, z), STONE * 0.85, 0.03)
			_collider(Vector3(1.05, 6, 1.05), Vector3(x, 3, z))
			if (index + (0 if side < 0 else 1)) % 2 == 0:
				_torch(Vector3(x - side * 0.68, 2.35, z), -side)
		# Broken ribs of the vault across the hall.
		for step: int in 9:
			var angle: float = PI * (step + 0.5) / 9.0
			if index == 2 and step in [3, 4, 5]:
				continue
			var at: Vector3 = Vector3(cos(angle) * 4.3, 5.4 + sin(angle) * 2.3, z)
			stone.box(Vector3(1.35, 0.5, 0.7), Transform3D(Basis(Vector3.BACK, angle - PI / 2.0), at), STONE * _rng.randf_range(0.6, 0.85), 0.035)
		z -= 5.4
		index += 1
	add_child(stone.build(0.85))


func _torch(at: Vector3, direction: int) -> void:
	var iron: LowPolyBatch = LowPolyBatch.new(14)
	iron.box(Vector3(0.35, 0.05, 0.05), _at(-direction * 0.15, -0.16, 0), Color("17140f"))
	iron.prism(0.1, 0.05, 0.3, 6, _at(0, -0.1, 0), Color("1e1913"))
	var holder: MeshInstance3D = iron.build(0.5, 0.6)
	holder.position = at
	holder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(holder)
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = Color("ff8a3c")
	light.omni_range = 9.0
	light.omni_attenuation = 1.3
	light.light_volumetric_fog_energy = 1.4
	light.shadow_enabled = true
	light.shadow_bias = 0.04
	light.position = at + Vector3(direction * 0.12, 0.35, 0)
	add_child(light)
	_torches.append(light)
	_flame(at + Vector3(0, 0.08, 0), 1.0)


func _flame(at: Vector3, size: float) -> void:
	var process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.06 * size
	process.direction = Vector3.UP
	process.spread = 12.0
	process.initial_velocity_min = 0.5 * size
	process.initial_velocity_max = 1.0 * size
	process.gravity = Vector3(0, 0.6, 0)
	process.angle_min = -180.0
	process.angle_max = 180.0
	var shrink: Curve = Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0))
	var shrink_texture: CurveTexture = CurveTexture.new()
	shrink_texture.curve = shrink
	process.scale_curve = shrink_texture
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, Color(1.0, 0.62, 0.2))
	ramp.set_color(1, Color(0.8, 0.12, 0.02))
	var ramp_texture: GradientTexture1D = GradientTexture1D.new()
	ramp_texture.gradient = ramp
	process.color_ramp = ramp_texture
	var chunk: BoxMesh = BoxMesh.new()
	chunk.size = Vector3.ONE * 0.085 * size
	var glow: StandardMaterial3D = StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.vertex_color_use_as_albedo = true
	glow.albedo_color = Color(1.35, 0.8, 0.42)
	chunk.material = glow
	var particles: GPUParticles3D = GPUParticles3D.new()
	particles.amount = 34
	particles.lifetime = 0.55
	particles.preprocess = 1.0
	particles.process_material = process
	particles.draw_pass_1 = chunk
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.position = at
	add_child(particles)


func _build_props() -> void:
	var stone: LowPolyBatch = LowPolyBatch.new(15)
	for i: int in 4:
		var side: int = -1 if i % 2 == 0 else 1
		var at: Vector3 = Vector3(side * 5.9, 0, 9.5 - i * 5.4)
		stone.box(Vector3(1.1, 0.7, 2.3), Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.35), STONE * 0.8, 0.03)
		stone.box(Vector3(1.25, 0.18, 2.45), Transform3D(Basis.from_euler(Vector3(0, 0.12 * i, 0.07 * side)), at + Vector3(0.08 * i, 0.8, 0)), STONE * 0.95, 0.03)
		_collider(Vector3(1.2, 1.6, 2.4), at + Vector3.UP * 0.5)
	for i: int in 90:
		var near_wall: float = _rng.randf_range(4.9, 6.9) * (1 if _rng.randf() > 0.5 else -1)
		var radius: float = _rng.randf_range(0.05, 0.24)
		stone.rock(radius, Transform3D(Basis.from_euler(Vector3(_rng.randf() * TAU, _rng.randf() * TAU, 0)), Vector3(near_wall, radius * 0.5, _rng.randf_range(FAR + 1, NEAR - 1))), STONE * _rng.randf_range(0.6, 0.95), radius * 0.25)
	add_child(stone.build(0.9))

	var bones: LowPolyBatch = LowPolyBatch.new(16)
	for i: int in 40:
		var at: Vector3 = Vector3(_rng.randf_range(-6.5, 6.5), 0.05, _rng.randf_range(FAR + 2, 9))
		if absf(at.x) < 3.2 and i % 3 != 0:
			at.x = signf(at.x) * _rng.randf_range(4.9, 6.6)
		if i % 4 == 0:
			bones.rock(0.11, Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.05), Color("a3977c"), 0.01)
		else:
			bones.prism(0.022, 0.03, 0.4, 5, Transform3D(Basis.from_euler(Vector3(PI / 2.0, _rng.randf() * TAU, 0)), at), Color("a3977c"), 0.005)
	add_child(bones.build(0.8))

	var wax: LowPolyBatch = LowPolyBatch.new(17)
	var wicks: LowPolyBatch = LowPolyBatch.new(18)
	for center: Vector3 in [Vector3(-5.9, 0.9, 9.5), Vector3(5.9, 0.9, -6.7), Vector3(-2.2, 0.5, FAR + 2.6), Vector3(2.2, 0.5, FAR + 2.6)]:
		for i: int in 6:
			var height: float = _rng.randf_range(0.1, 0.32)
			var at: Vector3 = center + Vector3(_rng.randf_range(-0.35, 0.35), height * 0.5, _rng.randf_range(-0.4, 0.4))
			wax.prism(0.035, 0.045, height, 6, Transform3D(Basis.IDENTITY, at), Color("b8a888"), 0.004)
			wicks.prism(0.0, 0.018, 0.07, 5, Transform3D(Basis.IDENTITY, at + Vector3.UP * (height * 0.5 + 0.04)), Color("ffb04a"))
		var light: OmniLight3D = OmniLight3D.new()
		light.light_color = Color("ff9d4d")
		light.light_energy = 0.9
		light.omni_range = 3.2
		light.position = center + Vector3.UP * 0.6
		add_child(light)
	add_child(wax.build(0.6))
	add_child(wicks.build(1.0, 0.0, 9.0))


func _build_altar() -> void:
	var stone: LowPolyBatch = LowPolyBatch.new(19)
	stone.box(Vector3(6.5, 0.25, 2.2), _at(0, 0.12, FAR + 1.6), STONE * 0.8, 0.02)
	stone.box(Vector3(5.2, 0.25, 1.6), _at(0, 0.37, FAR + 1.4), STONE * 0.9, 0.02)
	stone.box(Vector3(2.0, 1.0, 0.9), _at(0, 1.0, FAR + 1.1), STONE, 0.03)
	for side: int in [-1, 1]:
		stone.prism(0.16, 0.34, 3.6, 5, Transform3D(Basis(Vector3.BACK, side * 0.1), Vector3(side * 1.7, 2.2, FAR + 0.7)), STONE * 0.7, 0.05)
	add_child(stone.build(0.8))
	_collider(Vector3(6.5, 2.5, 2.2), Vector3(0, 1.2, FAR + 1.5))

	# The fire where the player starts.
	var ash: LowPolyBatch = LowPolyBatch.new(21)
	for i: int in 9:
		var angle: float = TAU * i / 9.0
		ash.rock(0.13, _at(cos(angle) * 0.5, 0.06, sin(angle) * 0.5), STONE * 0.7, 0.03)
	for i: int in 5:
		ash.prism(0.03, 0.045, 0.7, 5, Transform3D(Basis.from_euler(Vector3(0.9, i * 1.25, 0)), Vector3(0, 0.15, 0)), Color("20140c"), 0.008)
	var fire: MeshInstance3D = ash.build(0.95)
	fire.position = Vector3(2.0, 0, NEAR - 3.2)
	add_child(fire)
	_flame(fire.position + Vector3.UP * 0.2, 1.7)
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = Color("ff7a2e")
	light.omni_range = 8.0
	light.shadow_enabled = true
	light.position = fire.position + Vector3.UP * 0.9
	add_child(light)
	_torches.append(light)


func _build_dust() -> void:
	var process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(HALF_WIDTH, 2.5, (NEAR - FAR) * 0.5)
	process.gravity = Vector3.ZERO
	process.initial_velocity_min = 0.03
	process.initial_velocity_max = 0.14
	process.spread = 180.0
	var mote: QuadMesh = QuadMesh.new()
	mote.size = Vector2.ONE * 0.018
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_color = Color("b9a58a")
	mote.material = material
	var dust: GPUParticles3D = GPUParticles3D.new()
	dust.amount = 420
	dust.lifetime = 12.0
	dust.preprocess = 12.0
	dust.process_material = process
	dust.draw_pass_1 = mote
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust.position = Vector3(0, 2.6, (NEAR + FAR) * 0.5)
	add_child(dust)


func _collider(size: Vector3, at: Vector3) -> void:
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	body.position = at
	body.add_child(collision)
	add_child(body)


func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))

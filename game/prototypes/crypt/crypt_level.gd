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
	env.ambient_light_energy = 0.42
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
	var tiles: PixelBatch = PixelBatch.new(11)
	var size: float = 1.0
	for x: int in int(HALF_WIDTH * 2.0 / size) + 1:
		for z: int in int((NEAR - FAR) / size) + 1:
			# Blocks sink by whole texels, and only beside the walking path.
			var at: Vector3 = Vector3(-HALF_WIDTH + x * size, -0.5 - _rng.randi_range(0, 1) / 16.0 * float(_rng.randf() < 0.3), FAR + z * size)
			if absf(at.x) < 4.5 or absf(at.x) > 6.5:
				at.y = -0.5
			tiles.box(Vector3.ONE * size, Transform3D(Basis.IDENTITY, at), STONE * _rng.randf_range(0.62, 0.85))
	add_child(tiles.build(0.7, 0.0, 0.0, 0.2))
	_collider(Vector3(40, 1, 60), Vector3(0, -0.5, 0))


func _build_walls() -> void:
	var stones: PixelBatch = PixelBatch.new(12)
	for side: int in [-1, 1]:
		for row: int in 7:
			var z: float = FAR - 0.5 * (row % 2)
			while z < NEAR + 1.0:
				var length: float = _rng.randi_range(2, 4) * 0.5
				var inset: float = _rng.randi_range(-1, 1) / 16.0
				stones.box(Vector3(0.8, 0.93, length), _at(side * (HALF_WIDTH + 0.7) + inset, 0.45 + row * 0.93, z + length * 0.5), STONE * _rng.randf_range(0.55, 0.9))
				z += length
		_collider(Vector3(1, 12, NEAR - FAR + 4.0), Vector3(side * (HALF_WIDTH + 0.8), 5, (NEAR + FAR) * 0.5))
	for z: float in [NEAR + 0.6, FAR - 0.6]:
		for row: int in 7:
			var x: float = -HALF_WIDTH - 0.5 * (row % 2)
			while x < HALF_WIDTH + 0.5:
				var length: float = _rng.randi_range(2, 4) * 0.5
				stones.box(Vector3(length, 0.93, 0.8), _at(x + length * 0.5, 0.45 + row * 0.93, z + _rng.randi_range(-1, 1) / 16.0), STONE * _rng.randf_range(0.55, 0.9))
				x += length
		_collider(Vector3(20, 12, 1), Vector3(0, 5, z))
	add_child(stones.build(0.9, 0.0, 0.0, 0.26))


func _build_pillars() -> void:
	var stone: PixelBatch = PixelBatch.new(13)
	var z: float = NEAR - 5.0
	var index: int = 0
	while z > FAR + 7.0:
		for side: int in [-1, 1]:
			var x: float = side * 4.3
			stone.box(Vector3(1.5, 0.4, 1.5), _at(x, 0.1, z), STONE * 0.8)
			stone.box(Vector3(1.25, 0.25, 1.25), _at(x, 0.42, z), STONE * 0.9)
			for part: int in 4:
				stone.box(Vector3(1.0, 1.1, 1.0), _at(x, 1.1 + part * 1.1, z), STONE * _rng.randf_range(0.75, 0.95))
			stone.box(Vector3(1.25, 0.25, 1.25), _at(x, 5.07, z), STONE * 0.9)
			stone.box(Vector3(1.6, 0.35, 1.6), _at(x, 5.37, z), STONE * 0.8)
			_collider(Vector3(1.05, 6, 1.05), Vector3(x, 3, z))
			if (index + (0 if side < 0 else 1)) % 2 == 0:
				_torch(Vector3(x - side * 0.72, 2.35, z), -side)
		# Broken ribs of the vault, stacked like stairs.
		for step: int in 18:
			var x: float = -4.25 + step * 0.5
			if index == 2 and absf(x) < 1.6:
				continue
			var low: float = _arch(absf(x) + 0.25)
			var high: float = _arch(maxf(absf(x) - 0.25, 0.0)) + 0.5
			stone.box(Vector3(0.5, high - low, 0.75), _at(x, (low + high) * 0.5, z), STONE * _rng.randf_range(0.6, 0.85))
		z -= 5.4
		index += 1
	add_child(stone.build(0.88, 0.0, 0.0, 0.22))


func _arch(x: float) -> float:
	return snappedf(5.5 + sqrt(maxf(1.0 - pow(x / 4.5, 2.0), 0.0)) * 2.2, 0.125)


func _torch(at: Vector3, direction: int) -> void:
	var iron: PixelBatch = PixelBatch.new(14, PixelBatch.CHARACTER_DENSITY)
	iron.box(Vector3(0.35, 0.07, 0.07), _at(-direction * 0.15, -0.16, 0), Color("17140f"))
	iron.box(Vector3(0.1, 0.34, 0.1), _at(0, -0.14, 0), Color("4a2f1a"))
	iron.box(Vector3(0.16, 0.1, 0.16), _at(0, 0.02, 0), Color("2a2622"))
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
	var stone: PixelBatch = PixelBatch.new(15)
	for i: int in 4:
		var side: int = -1 if i % 2 == 0 else 1
		var at: Vector3 = Vector3(side * 5.9, 0, 9.5 - i * 5.4)
		stone.box(Vector3(1.1, 0.8, 2.3), _at(at.x, 0.3, at.z), STONE * 0.8)
		stone.box(Vector3(1.25, 0.2, 2.45), _at(at.x + i / 16.0, 0.8, at.z), STONE * 0.95)
		_collider(Vector3(1.2, 1.6, 2.4), at + Vector3.UP * 0.5)
	for i: int in 90:
		var near_wall: float = _rng.randf_range(4.9, 6.9) * (1 if _rng.randf() > 0.5 else -1)
		var size: float = _rng.randi_range(2, 7) / 16.0
		stone.chunk(size, Transform3D(Basis(Vector3.UP, _rng.randi_range(0, 3) * PI / 8.0), Vector3(near_wall, size * 0.35, _rng.randf_range(FAR + 1, NEAR - 1))), STONE * _rng.randf_range(0.6, 0.95))
	add_child(stone.build(0.9, 0.0, 0.0, 0.25))

	var bones: PixelBatch = PixelBatch.new(16, PixelBatch.CHARACTER_DENSITY)
	for i: int in 40:
		var at: Vector3 = Vector3(_rng.randf_range(-6.5, 6.5), 0.03, _rng.randf_range(FAR + 2, 9))
		if absf(at.x) < 3.2 and i % 3 != 0:
			at.x = signf(at.x) * _rng.randf_range(4.9, 6.6)
		if i % 4 == 0:
			bones.box(Vector3(0.24, 0.2, 0.24), Transform3D(Basis(Vector3.UP, i), at + Vector3.UP * 0.05), Color("a3977c"))
			for side: int in [-1, 1]:
				bones.box(Vector3(0.07, 0.07, 0.02), Transform3D(Basis(Vector3.UP, i), at + Vector3.UP * 0.06) * _at(0.06 * side, 0, -0.12), Color("14100c"))
		else:
			bones.box(Vector3(0.06, 0.06, 0.4), Transform3D(Basis(Vector3.UP, _rng.randi_range(0, 7) * PI / 8.0), at), Color("a3977c"))
	add_child(bones.build(0.8))

	var wax: PixelBatch = PixelBatch.new(17, PixelBatch.CHARACTER_DENSITY)
	var wicks: PixelBatch = PixelBatch.new(18, PixelBatch.CHARACTER_DENSITY)
	for center: Vector3 in [Vector3(-5.9, 0.9, 9.5), Vector3(5.9, 0.9, -6.7), Vector3(-2.2, 0.49, FAR + 1.75), Vector3(2.2, 0.49, FAR + 1.75)]:
		for i: int in 6:
			var height: float = _rng.randf_range(0.1, 0.32)
			var at: Vector3 = center + Vector3(_rng.randf_range(-0.35, 0.35), height * 0.5, _rng.randf_range(-0.4, 0.4))
			wax.box(Vector3(0.09, height, 0.09), Transform3D(Basis.IDENTITY, at), Color("b8a888"))
			wicks.box(Vector3(0.035, 0.07, 0.035), Transform3D(Basis.IDENTITY, at + Vector3.UP * (height * 0.5 + 0.04)), Color("ffb04a"))
		var light: OmniLight3D = OmniLight3D.new()
		light.light_color = Color("ff9d4d")
		light.light_energy = 0.9
		light.omni_range = 3.2
		light.position = center + Vector3.UP * 0.6
		add_child(light)
	add_child(wax.build(0.6))
	add_child(wicks.build(1.0, 0.0, 9.0))


func _build_altar() -> void:
	var stone: PixelBatch = PixelBatch.new(19)
	stone.box(Vector3(6.5, 0.25, 2.2), _at(0, 0.12, FAR + 1.6), STONE * 0.8)
	stone.box(Vector3(5.2, 0.25, 1.6), _at(0, 0.37, FAR + 1.4), STONE * 0.9)
	stone.box(Vector3(2.0, 1.0, 0.9), _at(0, 1.0, FAR + 1.1), STONE)
	for side: int in [-1, 1]:
		stone.column(0.3, 0.8, 3.6, _at(side * 2.2, 2.0, FAR + 0.7), STONE * 0.7)
	add_child(stone.build(0.85, 0.0, 0.0, 0.2))
	_collider(Vector3(6.5, 2.5, 2.2), Vector3(0, 1.2, FAR + 1.5))

	# The fire where the player starts.
	var ash: PixelBatch = PixelBatch.new(21)
	for i: int in 9:
		var angle: float = TAU * i / 9.0
		ash.chunk(0.25, _at(cos(angle) * 0.5, 0.06, sin(angle) * 0.5), STONE * 0.7)
	for i: int in 5:
		ash.box(Vector3(0.11, 0.7, 0.11), Transform3D(Basis.from_euler(Vector3(0.9, i * 1.25, 0)), Vector3(0, 0.15, 0)), Color("3a2415"))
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

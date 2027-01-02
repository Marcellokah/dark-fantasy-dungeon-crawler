class_name MenuBackdrop
extends Node3D
## The world behind the menu: cliff, misty valley, viaduct and the ruined cathedral in moonlight.

const STONE: Color = Color("4b4a50")
const PALE_STONE: Color = Color("77788a")
const ROCK: Color = Color("3a3b46")
const MOON_DIRECTION: Vector3 = Vector3(0.255, 0.30, -1.0)
## The cathedral's front door.
const CATHEDRAL: Vector3 = Vector3(28, -30, -175)
const CATHEDRAL_SCALE: float = 1.4
const TOWER_LEVEL: float = 12.0
const VALLEY: float = -46.0

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 7
	_build_environment()
	_build_cliff()
	_build_camp()
	_build_mountains()
	_build_viaduct()
	_build_cathedral()
	_build_fog()


func _build_environment() -> void:
	var sky_material: ShaderMaterial = ShaderMaterial.new()
	sky_material.shader = preload("res://src/visual/night_sky.gdshader")
	sky_material.set_shader_parameter(&"moon_direction", MOON_DIRECTION)
	var sky: Sky = Sky.new()
	sky.sky_material = sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("4a5c86")
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.25
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.04
	env.ssao_enabled = true
	env.ssao_intensity = 2.0
	env.fog_enabled = true
	env.fog_light_color = Color("33415c")
	env.fog_density = 0.0024
	env.fog_sky_affect = 0.0
	env.fog_height = -26.0
	env.fog_height_density = 0.03
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 0.95
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = env
	add_child(world)

	var moon: DirectionalLight3D = DirectionalLight3D.new()
	moon.light_color = Color("8fb0ff")
	moon.light_energy = 1.5
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 45.0
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.basis = Basis.looking_at(-MOON_DIRECTION)
	add_child(moon)
	# Cold skylight from the front left, so far walls facing the camera are not black.
	var fill: DirectionalLight3D = DirectionalLight3D.new()
	fill.light_color = Color("93a2c4")
	fill.light_energy = 0.55
	fill.basis = Basis.looking_at(Vector3(0.75, -0.55, -0.6))
	add_child(fill)


func _build_cliff() -> void:
	var ground: BlockMeshBuilder = BlockMeshBuilder.new(41)
	for x: int in range(-15, 17):
		var edge: int = -4 - int(absf(sin(x * 1.3)) * 2.2) - (2 if x > 5 else 0)
		for z: int in range(edge, 8):
			var near_edge: bool = z <= edge + 1
			var drop: float = _rng.randi_range(0, 2) / 16.0 if absf(x) > 3 or near_edge else 0.0
			var color: Color = Color("4a4238") if _rng.randf() < 0.45 else Color("45454c")
			ground.box(Vector3.ONE, _at(x, -0.5 - drop, z), color * _rng.randf_range(0.7, 0.95))
		# The face of the cliff, seen when the camera leaves it.
		for step: int in 5:
			ground.box(Vector3(1, 4, 1.5), _at(x, -3.0 - step * 4.0, edge + 0.25 + step * 0.25), ROCK * _rng.randf_range(0.6, 0.9))
	add_child(ground.build(0.95, 0.0, 0.0, 0.3))

	var rocks: BlockMeshBuilder = BlockMeshBuilder.new(42)
	for i: int in 46:
		var at: Vector3 = Vector3(_rng.randf_range(-11, 11), 0.05, _rng.randf_range(-5, 4))
		if absf(at.x - 1.3) < 3.0 and absf(at.z) < 2.6:
			continue
		rocks.chunk(_rng.randi_range(2, 6) / 16.0, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), at), ROCK * _rng.randf_range(0.8, 1.2))
	for spot: Vector3 in [Vector3(-6.0, 0.6, -3.4), Vector3(-7.4, 0.9, -2.4), Vector3(-8.6, 0.5, -3.2), Vector3(7.2, 0.5, -4.6)]:
		rocks.chunk(1.9, Transform3D(Basis(Vector3.UP, _rng.randf() * 0.6), spot), ROCK)
	add_child(rocks.build(0.95, 0.0, 0.0, 0.4))

	var grass: BlockMeshBuilder = BlockMeshBuilder.new(43)
	for i: int in 75:
		var tuft: Vector3 = Vector3(_rng.randf_range(-11, 12), 0, _rng.randf_range(-5, 3.0))
		if Vector2(tuft.x - 1.3, tuft.z).length() < 2.4:
			continue
		for blade: int in _rng.randi_range(4, 9):
			var height: float = _rng.randi_range(2, 7) / 32.0
			var lean: Basis = Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, _rng.randf_range(0.0, 0.5))
			var root: Vector3 = tuft + Vector3(_rng.randf_range(-0.18, 0.18), -0.04, _rng.randf_range(-0.18, 0.18))
			grass.box(Vector3(0.03125, height, 0.03125), Transform3D(lean, root + lean * Vector3(0, height * 0.5, 0)), Color("5b5a3a") * _rng.randf_range(0.6, 1.1))
	add_child(grass.build(1.0))


func _build_camp() -> void:
	var wood: BlockMeshBuilder = BlockMeshBuilder.new(44)
	_branch(wood, Transform3D(Basis(Vector3.BACK, 0.12), Vector3(5.6, -0.2, -3.2)), 2.1, 0.5, 5)
	_branch(wood, Transform3D(Basis(Vector3.BACK, -0.2), Vector3(-9.5, -0.2, -4.0)), 1.7, 0.4, 4)
	add_child(wood.build(0.95))
	var gear: BlockMeshBuilder = BlockMeshBuilder.new(45)
	# A backpack and a bedroll beside the fire.
	var turn: Basis = Basis(Vector3.UP, -0.5)
	gear.box(Vector3(0.5, 0.5, 0.3125), Transform3D(turn, Vector3(3.9, 0.25, -0.9)), Color("4a3524"))
	gear.box(Vector3(0.5625, 0.1875, 0.375), Transform3D(turn, Vector3(3.9, 0.53, -0.9)), Color("5d2a24"))
	gear.box(Vector3(0.9375, 0.25, 0.25), Transform3D(Basis(Vector3.UP, 0.3), Vector3(4.1, 0.125, -0.2)), Color("59503f"))
	add_child(gear.build(0.95))


## Dead tree: every branch ends in two or three thinner ones.
func _branch(wood: BlockMeshBuilder, at: Transform3D, length: float, width: float, depth: int) -> void:
	wood.box(Vector3(width, length + width * 0.5, width), at * _at(0, length * 0.5, 0), Color("2b2622") * _rng.randf_range(0.8, 1.15))
	if depth == 0:
		return
	var turn: float = _rng.randf() * TAU
	var count: int = 3 if depth > 3 else 2
	for i: int in count:
		var direction: Basis = Basis(Vector3.UP, turn + TAU * i / count) * Basis(Vector3.RIGHT, _rng.randf_range(0.35, 0.75))
		_branch(wood, at * Transform3D(direction, Vector3(0, length, 0)), length * _rng.randf_range(0.62, 0.8), maxf(width * 0.62, 0.05), depth - 1)


func _build_mountains() -> void:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = 9
	noise.frequency = 0.02
	for tier: int in 4:
		var mesh: BlockMeshBuilder = BlockMeshBuilder.new(50 + tier)
		var z: float = [-95.0, -165.0, -250.0, -350.0][tier]
		var width: float = [5.0, 7.0, 9.0, 12.0][tier]
		var gap: float = [44.0, 62.0, 40.0, 0.0][tier]
		var half: float = 190.0 + tier * 90.0
		var x: float = -half
		while x < half:
			var away: float = maxf(absf(x - 16.0 - tier * 3.0) - gap, 0.0)
			var ragged: float = noise.get_noise_2d(x, z * 3.0) * (22.0 + tier * 9.0) + _rng.randf_range(-3, 3)
			var height: float = minf(away * 0.6, 44.0 + tier * 14.0) + ragged + [0.0, 2.0, 16.0, 40.0][tier]
			for row: int in 2:
				var top: float = maxf(height - row * 9.0, 2.0)
				mesh.box(Vector3(width, top, width), _at(x + _rng.randf_range(-1, 1), VALLEY + top * 0.5, z + row * width * 0.9), ROCK * (0.45 + tier * 0.14) * _rng.randf_range(0.8, 1.0))
			x += width * 0.9
		_add_far(mesh)
	var floor_mesh: BlockMeshBuilder = BlockMeshBuilder.new(60)
	floor_mesh.box(Vector3(900, 2, 500), _at(0, VALLEY - 1.0, -230), Color("1d212b"))
	# The cathedral stands on a stepped hill.
	for step: int in 5:
		var size: float = 170.0 - step * 15.0
		floor_mesh.box(Vector3(size, 4.0, size), _at(CATHEDRAL.x, VALLEY + step * 3.2, CATHEDRAL.z - 50.0), ROCK * (0.7 + step * 0.06))
	_add_far(floor_mesh)


## A broken viaduct that leads from the cliff to the cathedral.
func _build_viaduct() -> void:
	var mesh: BlockMeshBuilder = BlockMeshBuilder.new(61)
	var from: Vector3 = Vector3(5, -11, -34)
	var to: Vector3 = CATHEDRAL + Vector3(0, -1, 16)
	var turn: Basis = Basis.looking_at(Vector3(to.x - from.x, 0, to.z - from.z))
	for i: int in 13:
		var at: Vector3 = from.lerp(to, i / 12.0)
		var height: float = at.y - VALLEY
		mesh.box(Vector3(5, height, 3), Transform3D(turn, Vector3(at.x, VALLEY + height * 0.5, at.z)), PALE_STONE * _rng.randf_range(0.7, 0.85))
		mesh.box(Vector3(6, 1.5, 5), Transform3D(turn, at + Vector3(0, -2.2, 0)), PALE_STONE * 0.8)
		if i == 12 or i == 3:
			continue
		var next: Vector3 = from.lerp(to, (i + 1) / 12.0)
		var middle: Vector3 = (at + next) * 0.5
		var length: float = at.distance_to(next)
		# Blocks stepping down toward the piers read as an arch.
		for side: float in [-1.0, 1.0]:
			for step: int in 3:
				mesh.box(Vector3(5, 1.4, 1.6), Transform3D(turn, middle + (next - at).normalized() * side * (length * 0.5 - 1.6 - step * 1.3) + Vector3(0, -3.6 + step * 1.0, 0)), PALE_STONE * 0.72)
			mesh.box(Vector3(0.7, 1.3, length), Transform3D(turn, middle + turn * Vector3(side * 2.9, 1.0, 0)), PALE_STONE * _rng.randf_range(0.75, 0.95))
		mesh.box(Vector3(6, 1.2, length), Transform3D(turn, middle), PALE_STONE * _rng.randf_range(0.75, 0.9))
	_add_far(mesh)


func _build_cathedral() -> void:
	var mesh: BlockMeshBuilder = BlockMeshBuilder.new(70)
	var dark: BlockMeshBuilder = BlockMeshBuilder.new(71)
	_tower(mesh, dark, Vector3(-15, 0, 0), 12.0, 62.0, true)
	_tower(mesh, dark, Vector3(15, 0, 0), 12.0, 47.0, false)
	# Front wall, stepped up to a broken gable around the rose window.
	for row: int in 17:
		var y: float = 1.5 + row * 2.6
		var half: float = 9.0 if row < 11 else 9.0 - (row - 10) * 1.3
		var column: float = -half
		while column < half:
			var hole: bool = Vector2(column + 1.0, y - 27.0).length() < 5.4 or (absf(column + 1.0) < 3.2 and y < 11.0) or (row > 13 and _rng.randf() < 0.4)
			if not hole:
				mesh.box(Vector3(2.05, 2.65, 3.5), _place(Vector3(column + 1.0, y, _rng.randf_range(-0.25, 0.25))), PALE_STONE * _rng.randf_range(0.72, 1.0))
			column += 2.0
	# Spokes of the rose window.
	for i: int in 4:
		mesh.box(Vector3(10.5, 0.55, 0.9), _place(Vector3(0, 27.0, 0)) * Transform3D(Basis(Vector3.BACK, PI * i / 4.0), Vector3.ZERO), PALE_STONE * 0.8)
	for i: int in 8:
		var turn: Basis = Basis(Vector3.BACK, TAU * i / 8.0)
		mesh.box(Vector3(2.3, 0.5, 0.9), _place(Vector3(0, 27.0, 0)) * Transform3D(turn, turn * Vector3(0, 2.8, 0)), PALE_STONE * 0.8)
	# Stepped frames of the three doors.
	for frame: int in 3:
		for side: float in [-1.0, 1.0]:
			mesh.box(Vector3(0.9, 11.5 + frame * 1.4, 1.2), _place(Vector3(side * (3.6 + frame * 0.9), 5.7 + frame * 0.7, 2.4 - frame * 0.5)), PALE_STONE * (0.95 - frame * 0.1))
		mesh.box(Vector3(8.1 + frame * 1.8, 0.9, 1.2), _place(Vector3(0, 11.6 + frame * 1.4, 2.4 - frame * 0.5)), PALE_STONE * (1.0 - frame * 0.1))
	# The nave: roofless ribs, walls with tall windows and flying buttresses.
	for bay: int in 8:
		var z: float = -7.0 - bay * 7.0
		var broken: bool = bay in [2, 3, 6]
		for side: float in [-1.0, 1.0]:
			var wall: float = 30.0 - (_rng.randf_range(4, 13) if broken else 0.0)
			mesh.box(Vector3(2, wall, 3), _place(Vector3(side * 11.0, wall * 0.5, z)), PALE_STONE * 0.8)
			mesh.box(Vector3(1.4, 9, 4.2), _place(Vector3(side * 11.0, 4.5, z - 3.5)), PALE_STONE * 0.7)
			mesh.box(Vector3(2.6, 23, 2.6), _place(Vector3(side * 24.0, 11.5, z)), PALE_STONE * 0.78)
			mesh.box(Vector3(1.6, 6, 1.6), _place(Vector3(side * 24.0, 26, z)), PALE_STONE * 0.9)
			for step: int in 6:
				mesh.box(Vector3(2.5, 1.4, 1.5), _place(Vector3(side * (22.0 - step * 2.0), 19.0 + step * 1.5, z)), PALE_STONE * 0.82)
			if not broken:
				for step: int in 6:
					mesh.box(Vector3(2.1, 2.1, 1.4), _place(Vector3(side * (10.5 - step * 1.9), 31.0 + step * 2.0, z)), PALE_STONE * 0.75)
	# Crossing tower with a tall, slender spire behind the front.
	mesh.box(Vector3(15, 52, 15), _place(Vector3(0, 26, -69)), PALE_STONE * 0.72)
	_spire(mesh, Vector3(0, 52, -69), 15.0, 46.0, 9)
	for x: float in [-7.0, 7.0]:
		for z: float in [-62.0, -76.0]:
			_spire(mesh, Vector3(x, 52, z), 3.2, 14.0, 4)
	_add_far(mesh)
	_add_far(dark)


func _tower(mesh: BlockMeshBuilder, dark: BlockMeshBuilder, base: Vector3, width: float, height: float, whole: bool) -> void:
	var levels: int = int(height / TOWER_LEVEL)
	for level: int in levels:
		var size: float = width - level * 0.7
		var y: float = (level + 0.5) * TOWER_LEVEL
		mesh.box(Vector3(size, TOWER_LEVEL, size), _place(base + Vector3(0, y, -size * 0.5 + 2.0)), PALE_STONE * _rng.randf_range(0.74, 0.88))
		mesh.box(Vector3(size + 1.4, 0.9, size + 1.4), _place(base + Vector3(0, y + TOWER_LEVEL * 0.5 - 0.4, -size * 0.5 + 2.0)), PALE_STONE * 0.98)
		for side: float in [-1.0, 1.0]:
			mesh.box(Vector3(1.8, TOWER_LEVEL, 1.8), _place(base + Vector3(side * size * 0.5, y, 2.2)), PALE_STONE * 0.93)
			# Tall lancet windows with a stepped, pointed top and a pale frame.
			var window: Vector3 = base + Vector3(side * 1.75, y - 1.4, 1.95)
			mesh.box(Vector3(2.5, 8.2, 0.5), _place(window + Vector3(0, 0.3, 0)), PALE_STONE * 1.05)
			mesh.box(Vector3(1.5, 1.4, 0.5), _place(window + Vector3(0, 5.0, 0)), PALE_STONE * 1.05)
			dark.box(Vector3(1.6, 7.4, 0.5), _place(window + Vector3(0, 0, 0.12)), Color("0a0c12"))
			dark.box(Vector3(0.8, 1.2, 0.5), _place(window + Vector3(0, 4.2, 0.12)), Color("0a0c12"))
	var top: float = levels * TOWER_LEVEL
	if whole:
		_spire(mesh, base + Vector3(0, top, -width * 0.5 + 2.0), width - 3.0, 27.0, 7)
		for side: float in [-1.0, 1.0]:
			_spire(mesh, base + Vector3(side * 4.2, top, 1.0), 2.4, 10.0, 4)
		return
	# The other tower lost its top: uneven stumps of wall.
	for i: int in 26:
		var tall: float = _rng.randf_range(1.0, 9.0) * (1.0 if i % 3 != 0 else 0.5)
		var around: float = TAU * i / 26.0
		var place: Vector3 = Vector3(clampf(cos(around) * 7.0, -4.6, 4.6), top + tall * 0.5, clampf(sin(around) * 7.0, -4.6, 4.6) - width * 0.5 + 2.0)
		mesh.box(Vector3(1.7, tall, 1.7), _place(base + place), PALE_STONE * _rng.randf_range(0.7, 0.95))


func _spire(mesh: BlockMeshBuilder, base: Vector3, width: float, height: float, steps: int) -> void:
	for step: int in steps:
		var size: float = width * (1.0 - float(step) / steps)
		mesh.box(Vector3(size, height / steps + 0.1, size), _place(base + Vector3(0, height * (step + 0.5) / steps, 0)), PALE_STONE * (0.7 + 0.03 * (step % 3)))


func _build_fog() -> void:
	var texture: NoiseTexture2D = NoiseTexture2D.new()
	texture.width = 256
	texture.height = 256
	texture.seamless = true
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.frequency = 0.012
	noise.fractal_octaves = 4
	texture.noise = noise
	# Distance, height of the sheet, its bottom, density.
	for sheet: Vector4 in [Vector4(-50, 26, -40, 0.4), Vector4(-85, 34, -46, 0.55), Vector4(-130, 38, -48, 0.6), Vector4(-158, 30, -46, 0.6), Vector4(-240, 74, -50, 0.65), Vector4(-335, 110, -50, 0.6)]:
		var quad: QuadMesh = QuadMesh.new()
		quad.size = Vector2(150.0 + absf(sheet.x) * 2.6, sheet.y)
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = preload("res://src/visual/fog_sheet.gdshader")
		material.set_shader_parameter(&"noise", texture)
		material.set_shader_parameter(&"density", sheet.w)
		material.set_shader_parameter(&"speed", 0.35 / absf(sheet.x))
		quad.material = material
		var node: MeshInstance3D = MeshInstance3D.new()
		node.mesh = quad
		node.position = Vector3(10, sheet.z + sheet.y * 0.5, sheet.x)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


func _add_far(mesh: BlockMeshBuilder) -> void:
	var node: MeshInstance3D = mesh.build(0.95)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _place(offset: Vector3) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ONE * CATHEDRAL_SCALE), CATHEDRAL + offset * CATHEDRAL_SCALE)


func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))

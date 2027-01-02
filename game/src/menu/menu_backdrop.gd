class_name MenuBackdrop
extends Node3D
## The world behind the menu: cliff, misty valley, viaduct and the ruined cathedral in moonlight.

const MOON_DIRECTION: Vector3 = Vector3(0.255, 0.30, -1.0)
## The cathedral's front door.
const CATHEDRAL: Vector3 = Vector3(28, -30, -175)
const CATHEDRAL_SCALE: float = 1.4
const TOWER_LEVEL: float = 12.0
const VALLEY: float = -46.0

@export var look: MenuLook
@export var moon_energy: float = 1.3
## Cold skylight from the front left, so far walls facing the camera are not black.
@export var fill_energy: float = 0.65
@export var mist_speed: float = 0.03
@export var ash_count: int = 220
## The gate is fully black up to this distance in meters, and takes the whole fog from the next one on.
@export var gate_black_until: float = 90.0
@export var gate_fogged_from: float = 170.0
## A sheet of fog thins out from this distance in meters, and is gone where the camera crosses it.
@export var sheet_fade_distance: float = 24.0

## Draws every form of the landscape: a changed order of calls changes the shapes.
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _surfaces: MenuSurfaces
## The black lining of the hall behind the gate, where the launch flight ends.
var gate_darkness: MeshInstance3D
## The density of every sheet of fog, seen from far.
var _sheets: Dictionary[MeshInstance3D, float] = {}


func _ready() -> void:
	# After the camera, so the sheets follow its place in the same frame.
	process_priority = 1
	_rng.seed = 7
	_surfaces = MenuSurfaces.shared(look)
	_build_environment()
	_build_cliff()
	_build_camp()
	_build_mountains()
	_build_viaduct()
	_build_cathedral()
	_build_fog()
	_build_air()


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	for sheet: MeshInstance3D in _sheets:
		var away: float = absf(sheet.to_local(camera.global_position).z)
		var material: ShaderMaterial = sheet.get_active_material(0)
		material.set_shader_parameter(&"density", _sheets[sheet] * smoothstep(0.0, sheet_fade_distance, away))


func _build_environment() -> void:
	var sky_material: ShaderMaterial = ShaderMaterial.new()
	sky_material.shader = preload("res://src/visual/night_sky.gdshader")
	sky_material.set_shader_parameter(&"moon_direction", MOON_DIRECTION)
	sky_material.set_shader_parameter(&"zenith", look.sky_color)
	sky_material.set_shader_parameter(&"horizon", look.fog_color.lightened(0.12))
	sky_material.set_shader_parameter(&"moon_color", look.moon_color)
	sky_material.set_shader_parameter(&"halo_color", look.moon_color.darkened(0.55))
	sky_material.set_shader_parameter(&"cloud_color", look.fog_color)
	sky_material.set_shader_parameter(&"clouds", _noise_texture(0.012))
	var sky: Sky = Sky.new()
	sky.sky_material = sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = look.ambient_color
	env.ambient_light_energy = look.ambient_energy
	# Nothing here mirrors, so the moving sky costs no reflections.
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.25
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.04
	env.ssao_enabled = true
	env.ssao_intensity = 2.0
	env.fog_enabled = true
	env.fog_light_color = look.fog_color
	env.fog_density = 0.0024
	env.fog_sky_affect = 0.0
	env.fog_height = -26.0
	env.fog_height_density = 0.03
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = look.haze_density
	env.volumetric_fog_albedo = look.mist_color
	env.volumetric_fog_length = 30.0
	env.volumetric_fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 0.95
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = env
	add_child(world)

	var moon: DirectionalLight3D = DirectionalLight3D.new()
	moon.light_color = look.moon_color
	moon.light_energy = moon_energy
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 45.0
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.basis = Basis.looking_at(-MOON_DIRECTION)
	add_child(moon)
	var fill: DirectionalLight3D = DirectionalLight3D.new()
	fill.light_color = look.mist_color
	fill.light_energy = fill_energy
	fill.basis = Basis.looking_at(Vector3(0.75, -0.55, -0.6))
	add_child(fill)


func _build_cliff() -> void:
	var ground: PaintedMeshBuilder = _surfaces.world_blocks(MenuSurfaces.Surface.GROUND)
	var rocks: PaintedMeshBuilder = _surfaces.world_blocks(MenuSurfaces.Surface.ROCK)
	for x: int in range(-15, 17):
		var edge: int = -4 - int(absf(sin(x * 1.3)) * 2.2) - (2 if x > 5 else 0)
		for z: int in range(edge, 8):
			var near_edge: bool = z <= edge + 1
			var drop: float = _rng.randi_range(0, 2) / 16.0 if absf(x) > 3 or near_edge else 0.0
			var mud: float = 0.85 if _rng.randf() < 0.45 else 1.0
			ground.box(Vector3.ONE, Vector3(x, -0.5 - drop, z), mud * _rng.randf_range(0.8, 1.0))
		# The face of the cliff, seen when the camera leaves it.
		for step: int in 5:
			rocks.box(Vector3(1, 4, 1.5), Vector3(x, -3.0 - step * 4.0, edge + 0.25 + step * 0.25), _rng.randf_range(0.6, 0.9))
	add_child(ground.build())

	var sizes: RandomNumberGenerator = RandomNumberGenerator.new()
	sizes.seed = 42
	for i: int in 46:
		var at: Vector3 = Vector3(_rng.randf_range(-11, 11), 0.05, _rng.randf_range(-5, 4))
		if absf(at.x - 1.3) < 3.0 and absf(at.z) < 2.6:
			continue
		rocks.chunk(_rng.randi_range(2, 6) / 16.0, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), at), sizes, _rng.randf_range(0.7, 1.0))
	for spot: Vector3 in [Vector3(-6.0, 0.6, -3.4), Vector3(-7.4, 0.9, -2.4), Vector3(-8.6, 0.5, -3.2), Vector3(7.2, 0.5, -4.6)]:
		rocks.chunk(1.9, Transform3D(Basis(Vector3.UP, _rng.randf() * 0.6), spot), sizes, 0.9)
	add_child(rocks.build())

	var grass: PaintedMeshBuilder = _surfaces.world_blocks(MenuSurfaces.Surface.GRASS)
	for i: int in 75:
		var tuft: Vector3 = Vector3(_rng.randf_range(-11, 12), 0, _rng.randf_range(-5, 3.0))
		if Vector2(tuft.x - 1.3, tuft.z).length() < 2.4:
			continue
		for blade: int in _rng.randi_range(4, 9):
			var height: float = _rng.randi_range(2, 7) / 32.0
			var lean: Basis = Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, _rng.randf_range(0.0, 0.5))
			var root: Vector3 = tuft + Vector3(_rng.randf_range(-0.18, 0.18), -0.04, _rng.randf_range(-0.18, 0.18))
			grass.turned_box(Vector3(0.03125, height, 0.03125), Transform3D(lean, root + lean * Vector3(0, height * 0.5, 0)), _rng.randf_range(0.6, 1.1))
	add_child(grass.build())


func _build_camp() -> void:
	var wood: PaintedMeshBuilder = _surfaces.world_blocks(MenuSurfaces.Surface.WOOD)
	_branch(wood, Transform3D(Basis(Vector3.BACK, 0.12), Vector3(5.6, -0.2, -3.2)), 2.1, 0.5, 5)
	_branch(wood, Transform3D(Basis(Vector3.BACK, -0.2), Vector3(-9.5, -0.2, -4.0)), 1.7, 0.4, 4)
	add_child(wood.build())
	var leather: PaintedMeshBuilder = _surfaces.character_blocks(MenuSurfaces.Surface.LEATHER)
	var cloth: PaintedMeshBuilder = _surfaces.character_blocks(MenuSurfaces.Surface.CLOTH)
	# A backpack and a bedroll beside the fire.
	var turn: Basis = Basis(Vector3.UP, -0.5)
	leather.turned_box(Vector3(0.5, 0.5, 0.3125), Transform3D(turn, Vector3(3.9, 0.25, -0.9)))
	cloth.turned_box(Vector3(0.5625, 0.1875, 0.375), Transform3D(turn, Vector3(3.9, 0.53, -0.9)))
	leather.turned_box(Vector3(0.9375, 0.25, 0.25), Transform3D(Basis(Vector3.UP, 0.3), Vector3(4.1, 0.125, -0.2)))
	add_child(leather.build())
	add_child(cloth.build())


## Dead tree: every branch ends in two or three thinner ones.
func _branch(wood: PaintedMeshBuilder, at: Transform3D, length: float, width: float, depth: int) -> void:
	wood.turned_box(Vector3(width, length + width * 0.5, width), at * _at(0, length * 0.5, 0), _rng.randf_range(0.8, 1.15))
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
		var mesh: PaintedMeshBuilder = _surfaces.world_blocks(MenuSurfaces.Surface.MOUNTAIN)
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
				mesh.turned_box(Vector3(width, top, width), _at(x + _rng.randf_range(-1, 1), VALLEY + top * 0.5, z + row * width * 0.9), (0.45 + tier * 0.14) * _rng.randf_range(0.8, 1.0))
			x += width * 0.9
		_add_far(mesh)
	var floor_mesh: PaintedMeshBuilder = _surfaces.world_blocks(MenuSurfaces.Surface.MOUNTAIN)
	floor_mesh.turned_box(Vector3(900, 2, 500), _at(0, VALLEY - 1.0, -230), 0.6)
	# The cathedral stands on a stepped hill.
	for step: int in 5:
		var size: float = 170.0 - step * 15.0
		floor_mesh.turned_box(Vector3(size, 4.0, size), _at(CATHEDRAL.x, VALLEY + step * 3.2, CATHEDRAL.z - 50.0), (0.7 + step * 0.06))
	_add_far(floor_mesh)


## A broken viaduct that leads from the cliff to the cathedral.
func _build_viaduct() -> void:
	var mesh: PaintedMeshBuilder = _surfaces.world_blocks(MenuSurfaces.Surface.FAR_STONE)
	var from: Vector3 = Vector3(5, -11, -34)
	var to: Vector3 = CATHEDRAL + Vector3(0, -1, 16)
	var turn: Basis = Basis.looking_at(Vector3(to.x - from.x, 0, to.z - from.z))
	for i: int in 13:
		var at: Vector3 = from.lerp(to, i / 12.0)
		var height: float = at.y - VALLEY
		mesh.turned_box(Vector3(5, height, 3), Transform3D(turn, Vector3(at.x, VALLEY + height * 0.5, at.z)), _rng.randf_range(0.7, 0.85))
		mesh.turned_box(Vector3(6, 1.5, 5), Transform3D(turn, at + Vector3(0, -2.2, 0)), 0.8)
		if i == 12 or i == 3:
			continue
		var next: Vector3 = from.lerp(to, (i + 1) / 12.0)
		var middle: Vector3 = (at + next) * 0.5
		var length: float = at.distance_to(next)
		# Blocks stepping down toward the piers read as an arch.
		for side: float in [-1.0, 1.0]:
			for step: int in 3:
				mesh.turned_box(Vector3(5, 1.4, 1.6), Transform3D(turn, middle + (next - at).normalized() * side * (length * 0.5 - 1.6 - step * 1.3) + Vector3(0, -3.6 + step * 1.0, 0)), 0.72)
			mesh.turned_box(Vector3(0.7, 1.3, length), Transform3D(turn, middle + turn * Vector3(side * 2.9, 1.0, 0)), _rng.randf_range(0.75, 0.95))
		mesh.turned_box(Vector3(6, 1.2, length), Transform3D(turn, middle), _rng.randf_range(0.75, 0.9))
	_add_far(mesh)


func _build_cathedral() -> void:
	var mesh: PaintedMeshBuilder = _surfaces.world_blocks(MenuSurfaces.Surface.FAR_STONE)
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
				mesh.turned_box(Vector3(2.05, 2.65, 3.5), _place(Vector3(column + 1.0, y, _rng.randf_range(-0.25, 0.25))), _rng.randf_range(0.72, 1.0))
			column += 2.0
	# Spokes of the rose window.
	for i: int in 4:
		mesh.turned_box(Vector3(10.5, 0.55, 0.9), _place(Vector3(0, 27.0, 0)) * Transform3D(Basis(Vector3.BACK, PI * i / 4.0), Vector3.ZERO), 0.8)
	for i: int in 8:
		var turn: Basis = Basis(Vector3.BACK, TAU * i / 8.0)
		mesh.turned_box(Vector3(2.3, 0.5, 0.9), _place(Vector3(0, 27.0, 0)) * Transform3D(turn, turn * Vector3(0, 2.8, 0)), 0.8)
	# Stepped frames of the three doors.
	for frame: int in 3:
		for side: float in [-1.0, 1.0]:
			mesh.turned_box(Vector3(0.9, 11.5 + frame * 1.4, 1.2), _place(Vector3(side * (3.6 + frame * 0.9), 5.7 + frame * 0.7, 2.4 - frame * 0.5)), (0.95 - frame * 0.1))
		mesh.turned_box(Vector3(8.1 + frame * 1.8, 0.9, 1.2), _place(Vector3(0, 11.6 + frame * 1.4, 2.4 - frame * 0.5)), (1.0 - frame * 0.1))
	# The nave: roofless ribs, walls with tall windows and flying buttresses.
	for bay: int in 8:
		var z: float = -7.0 - bay * 7.0
		var broken: bool = bay in [2, 3, 6]
		for side: float in [-1.0, 1.0]:
			var wall: float = 30.0 - (_rng.randf_range(4, 13) if broken else 0.0)
			mesh.turned_box(Vector3(2, wall, 3), _place(Vector3(side * 11.0, wall * 0.5, z)), 0.8)
			mesh.turned_box(Vector3(1.4, 9, 4.2), _place(Vector3(side * 11.0, 4.5, z - 3.5)), 0.7)
			mesh.turned_box(Vector3(2.6, 23, 2.6), _place(Vector3(side * 24.0, 11.5, z)), 0.78)
			mesh.turned_box(Vector3(1.6, 6, 1.6), _place(Vector3(side * 24.0, 26, z)), 0.9)
			for step: int in 6:
				mesh.turned_box(Vector3(2.5, 1.4, 1.5), _place(Vector3(side * (22.0 - step * 2.0), 19.0 + step * 1.5, z)), 0.82)
			if not broken:
				for step: int in 6:
					mesh.turned_box(Vector3(2.1, 2.1, 1.4), _place(Vector3(side * (10.5 - step * 1.9), 31.0 + step * 2.0, z)), 0.75)
	# Crossing tower with a tall, slender spire behind the front.
	mesh.turned_box(Vector3(15, 52, 15), _place(Vector3(0, 26, -69)), 0.72)
	_spire(mesh, Vector3(0, 52, -69), 15.0, 46.0, 9)
	for x: float in [-7.0, 7.0]:
		for z: float in [-62.0, -76.0]:
			_spire(mesh, Vector3(x, 52, z), 3.2, 14.0, 4)
	_build_gate_hall(mesh)
	_add_far(mesh)
	_add_far_node(dark.build(0.95))


## A closed hall behind the gate. Its lining takes no light. From far it fades into the fog like the walls
## around it, from near no fog lightens it.
func _build_gate_hall(mesh: PaintedMeshBuilder) -> void:
	# Inner size, in the units of the cathedral. It starts inside the front wall, and its floor lies just above the hill.
	const INNER: Vector3 = Vector3(11, 14.5, 16)
	const SHELL: float = 0.6
	var middle: Vector3 = Vector3(0, 6.5, -1.2 - INNER.z * 0.5)
	var lining: PaintedMeshBuilder = _surfaces.world_blocks(MenuSurfaces.Surface.MOUNTAIN)
	for side: float in [-1.0, 1.0]:
		var wall: Vector3 = middle + Vector3(side * (INNER.x + SHELL) * 0.5, 0, 0)
		mesh.turned_box(Vector3(SHELL, INNER.y, INNER.z), _place(wall + Vector3(side * SHELL, 0, 0)), 0.7)
		lining.turned_box(Vector3(SHELL, INNER.y, INNER.z), _place(wall))
		var level: Vector3 = middle + Vector3(0, side * (INNER.y + SHELL) * 0.5, 0)
		lining.turned_box(Vector3(INNER.x, SHELL, INNER.z), _place(level))
	mesh.turned_box(Vector3(INNER.x + SHELL * 4.0, SHELL, INNER.z + SHELL), _place(middle + Vector3(0, INNER.y * 0.5 + SHELL * 1.5, 0)), 0.7)
	lining.turned_box(Vector3(INNER.x, INNER.y, SHELL), _place(middle - Vector3(0, 0, (INNER.z + SHELL) * 0.5)))
	mesh.turned_box(Vector3(INNER.x, INNER.y, SHELL), _place(middle - Vector3(0, 0, (INNER.z + SHELL * 3.0) * 0.5)), 0.7)
	gate_darkness = lining.build()
	var near: StandardMaterial3D = _black()
	near.disable_fog = true
	# A least distance above the greatest one fades the layer out with distance.
	near.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	near.distance_fade_min_distance = gate_fogged_from
	near.distance_fade_max_distance = gate_black_until
	# Under it the same black with fog, which is all that is left from far.
	near.next_pass = _black()
	gate_darkness.material_override = near
	_add_far_node(gate_darkness)


func _black() -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color.BLACK
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


func _tower(mesh: PaintedMeshBuilder, dark: BlockMeshBuilder, base: Vector3, width: float, height: float, whole: bool) -> void:
	var levels: int = int(height / TOWER_LEVEL)
	for level: int in levels:
		var size: float = width - level * 0.7
		var y: float = (level + 0.5) * TOWER_LEVEL
		mesh.turned_box(Vector3(size, TOWER_LEVEL, size), _place(base + Vector3(0, y, -size * 0.5 + 2.0)), _rng.randf_range(0.74, 0.88))
		mesh.turned_box(Vector3(size + 1.4, 0.9, size + 1.4), _place(base + Vector3(0, y + TOWER_LEVEL * 0.5 - 0.4, -size * 0.5 + 2.0)), 0.98)
		for side: float in [-1.0, 1.0]:
			mesh.turned_box(Vector3(1.8, TOWER_LEVEL, 1.8), _place(base + Vector3(side * size * 0.5, y, 2.2)), 0.93)
			# Tall lancet windows with a stepped, pointed top and a pale frame.
			var window: Vector3 = base + Vector3(side * 1.75, y - 1.4, 1.95)
			mesh.turned_box(Vector3(2.5, 8.2, 0.5), _place(window + Vector3(0, 0.3, 0)), 1.05)
			mesh.turned_box(Vector3(1.5, 1.4, 0.5), _place(window + Vector3(0, 5.0, 0)), 1.05)
			dark.box(Vector3(1.6, 7.4, 0.5), _place(window + Vector3(0, 0, 0.12)), look.mortar)
			dark.box(Vector3(0.8, 1.2, 0.5), _place(window + Vector3(0, 4.2, 0.12)), look.mortar)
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
		mesh.turned_box(Vector3(1.7, tall, 1.7), _place(base + place), _rng.randf_range(0.7, 0.95))


func _spire(mesh: PaintedMeshBuilder, base: Vector3, width: float, height: float, steps: int) -> void:
	for step: int in steps:
		var size: float = width * (1.0 - float(step) / steps)
		mesh.turned_box(Vector3(size, height / steps + 0.1, size), _place(base + Vector3(0, height * (step + 0.5) / steps, 0)), (0.7 + 0.03 * (step % 3)))


func _build_fog() -> void:
	var texture: NoiseTexture2D = _noise_texture(0.012)
	# Distance, height of the sheet, its bottom, density.
	for sheet: Vector4 in [Vector4(-50, 26, -40, 0.4), Vector4(-85, 34, -46, 0.55), Vector4(-130, 38, -48, 0.6), Vector4(-158, 30, -46, 0.6), Vector4(-240, 74, -50, 0.65), Vector4(-335, 110, -50, 0.6)]:
		var quad: QuadMesh = QuadMesh.new()
		quad.size = Vector2(150.0 + absf(sheet.x) * 2.6, sheet.y)
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = preload("res://src/visual/fog_sheet.gdshader")
		material.set_shader_parameter(&"noise", texture)
		material.set_shader_parameter(&"tint", look.mist_color.darkened(0.45))
		material.set_shader_parameter(&"density", sheet.w)
		material.set_shader_parameter(&"speed", 0.35 / absf(sheet.x))
		quad.material = material
		var node: MeshInstance3D = MeshInstance3D.new()
		node.mesh = quad
		node.position = Vector3(10, sheet.z + sheet.y * 0.5, sheet.x)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_sheets[node] = sheet.w


## Ground mist at the camp, and ash that drifts through the air.
func _build_air() -> void:
	if look.mist_density > 0.0:
		add_child(GroundMist.create(look, Vector3(34, 5, 16), Vector3(0, 2, 0), mist_speed))
	var ash: ParticleCloud = ParticleCloud.sparks(look.moon_color.darkened(0.35), 0.5, Vector3(0.025, 0.012, 0.025), ash_count, 10.0, Vector3(20, 6, 12))
	ash.position = Vector3(0, 2.6, -2)
	add_child(ash.fly(Vector3(0.6, -0.4, 0.1), 0.25, 30.0, Vector3.ZERO, 0.5))


func _noise_texture(frequency: float) -> NoiseTexture2D:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.frequency = frequency
	noise.fractal_octaves = 4
	var texture: NoiseTexture2D = NoiseTexture2D.new()
	texture.width = 256
	texture.height = 256
	texture.seamless = true
	texture.noise = noise
	return texture


func _add_far(mesh: PaintedMeshBuilder) -> void:
	_add_far_node(mesh.build())


func _add_far_node(node: MeshInstance3D) -> void:
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _place(offset: Vector3) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ONE * CATHEDRAL_SCALE), CATHEDRAL + offset * CATHEDRAL_SCALE)


func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))

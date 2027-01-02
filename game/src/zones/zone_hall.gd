class_name ZoneHall
extends Node3D
## Sample hall that shows the look of a zone: walls, pillars, light and collision.

const HALF_WIDTH: float = 7.0
const NEAR: float = 20.0
const FAR: float = -20.0
const PILLAR_X: float = 4.3
const PILLAR_STEP: float = 5.4
const BAYS: int = 6
## The rib with this index has lost its middle part.
const BROKEN_RIB: int = 2
const BROKEN_HALF_WIDTH: float = 1.6
const TEXEL: float = 1.0 / SurfacePainter.DENSITY

@export var look: ZoneLook
@export var torch_energy: float = 3.4
## Share of the light that comes and goes.
@export var torch_flicker: float = 0.44
@export var chandelier_energy: float = 3.0
@export var mist_speed: float = 0.025

## Features add their blocks to these, so they share the textures of the hall.
var painter: SurfacePainter
var wall: PaintedMeshBuilder
var band: PaintedMeshBuilder
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _torches: Array[OmniLight3D] = []
var _mist_noise: NoiseTexture3D = NoiseTexture3D.new()
var _flicker: FastNoiseLite = FastNoiseLite.new()
var _flame_noise: NoiseTexture2D = NoiseTexture2D.new()
var _clock: float = 0.0
var _candle_spots: PackedVector3Array = []
var _plain_meshes: Dictionary[String, BoxMesh] = {}
var _flickering: Dictionary[OmniLight3D, float] = {}
var _shaft: PaintedMeshBuilder
var _hanging: PaintedMeshBuilder


func _ready() -> void:
	var mistakes: Array[String] = ["no look is set"] if look == null else look.problems()
	if not mistakes.is_empty():
		push_error("Zone hall cannot be built: %s" % ", ".join(mistakes))
		return
	rng.seed = 7
	_flicker.frequency = 0.9
	_prepare_flame_noise()
	painter = SurfacePainter.new(look)
	wall = PaintedMeshBuilder.new(painter.masonry(look.wall, look.wall_rows, look.wall_widths, 46, 26))
	band = PaintedMeshBuilder.new(painter.carved_band())
	_shaft = PaintedMeshBuilder.new(painter.carved_shaft())
	_hanging = PaintedMeshBuilder.new(painter.hanging())
	_build_environment()
	_build_mist()
	_build_floor()
	_build_walls()
	_build_pillars()
	if look.tombs:
		_build_tombs()
	_build_candles()
	_build_chandeliers()
	for feature: ZoneFeature in look.features:
		feature.build(self)
	add_child(wall.build(1.0 - 0.35 * look.wetness))
	add_child(band.build())
	add_child(_shaft.build())
	if look.hanging_rate > 0.0:
		add_child(_hanging.build(1.0, true))


## Middle of the wall section between two columns. Index runs from 0 to BAYS - 1.
static func bay_z(index: int) -> float:
	return NEAR - 6.0 - index * PILLAR_STEP


func torch_count() -> int:
	return _torches.size()


## Where the candles of the floor and tomb groups stand.
func candle_spots() -> PackedVector3Array:
	return _candle_spots


## Spreads stones over a wall without overlaps, because overlapping faces flicker.
static func scatter_stones(source: RandomNumberGenerator, attempts: int) -> Array[Rect2]:
	var stones: Array[Rect2] = []
	for i: int in attempts:
		var size: Vector2 = Vector2(source.randi_range(8, 18), source.randi_range(5, 10)) * TEXEL
		var at: Vector2 = Vector2(source.randf_range(FAR, NEAR), source.randf_range(0.9, 6.0)).snappedf(TEXEL)
		var stone: Rect2 = Rect2(at, size)
		if not stones.any(func(other: Rect2) -> bool: return other.intersects(stone, true)):
			stones.append(stone)
	return stones


func _process(delta: float) -> void:
	_clock += delta
	var row: float = 0.0
	for light: OmniLight3D in _flickering:
		light.light_energy = _flickering[light] * (1.0 + _flicker.get_noise_2d(_clock * 6.0, row) * torch_flicker)
		row += 40.0


func _build_environment() -> void:
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = look.fog_color
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = look.ambient_color
	env.ambient_light_energy = look.ambient_energy
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = look.corner_shadow > 0.0
	env.ssao_intensity = look.corner_shadow
	env.ssr_enabled = look.reflections
	env.ssr_max_steps = 32
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.fog_enabled = true
	env.fog_light_color = look.fog_color
	env.fog_density = look.fog_density
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = look.haze_density
	env.volumetric_fog_albedo = look.shaft_color
	env.volumetric_fog_length = 45.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.1
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = env
	add_child(world)
	if look.shaft_energy <= 0.0:
		return
	var shaft: SpotLight3D = SpotLight3D.new()
	shaft.light_color = look.shaft_color
	shaft.light_energy = look.shaft_energy
	shaft.light_volumetric_fog_energy = 5.0
	shaft.spot_range = 24.0
	shaft.spot_angle = 15.0
	shaft.shadow_enabled = true
	shaft.position = Vector3(3.5, 13.0, FAR + 3.0)
	add_child(shaft)
	shaft.look_at(Vector3(-0.5, 0, FAR + 7.5))


## Mist over the whole floor, torn by slow noise.
func _build_mist() -> void:
	if look.mist_density <= 0.0:
		return
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = look.texture_seed
	noise.frequency = 0.06
	_mist_noise.width = 48
	_mist_noise.height = 48
	_mist_noise.depth = 48
	_mist_noise.seamless = true
	_mist_noise.noise = noise
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = preload("res://src/visual/ground_mist.gdshader")
	material.set_shader_parameter(&"color", look.mist_color)
	material.set_shader_parameter(&"density", look.mist_density)
	material.set_shader_parameter(&"height", look.mist_height)
	material.set_shader_parameter(&"glow", look.mist_glow)
	material.set_shader_parameter(&"speed", mist_speed)
	material.set_shader_parameter(&"noise", _mist_noise)
	var mist: FogVolume = FogVolume.new()
	mist.size = Vector3(HALF_WIDTH * 2.0, 7.0, NEAR - FAR)
	mist.position.y = 3.0
	mist.material = material
	add_child(mist)


func _build_floor() -> void:
	var slabs: PaintedMeshBuilder = PaintedMeshBuilder.new(painter.masonry(look.floor_tones, Vector2i(14, 20), Vector2i(14, 30), 26, 0))
	slabs.box(Vector3(HALF_WIDTH * 2.0 + 2.0, 1, NEAR - FAR + 2.0), Vector3(0, -0.5, 0))
	# Loose slabs stay beside the walking path.
	for i: int in roundi(26 * look.wear):
		var size: Vector3 = Vector3(rng.randi_range(6, 16) * TEXEL, 2.0 * TEXEL, rng.randi_range(6, 16) * TEXEL)
		slabs.box(size, Vector3((-1 if i % 2 == 0 else 1) * rng.randf_range(5.2, 6.5), TEXEL, rng.randf_range(FAR + 1, NEAR - 1)).snappedf(TEXEL), rng.randf_range(0.8, 1.1))
	add_child(slabs.build(1.0 - 0.62 * look.wetness))
	var earth: PaintedMeshBuilder = PaintedMeshBuilder.new(painter.dirt())
	for i: int in roundi(16 * look.wear):
		var at: Vector3 = Vector3(rng.randf_range(-6.0, 6.0), 0.0, rng.randf_range(FAR + 2, NEAR - 2)).snappedf(TEXEL)
		# Overlapping flat blocks make a ragged, stepped patch.
		for piece: int in 5:
			var size: Vector3 = Vector3(rng.randi_range(8, 28) * TEXEL, 0.02 + (i * 5 + piece) * 0.0006, rng.randi_range(8, 28) * TEXEL)
			earth.box(size, at + Vector3(rng.randi_range(-10, 10), 0, rng.randi_range(-10, 10)) * TEXEL)
	if look.wear > 0.0:
		add_child(earth.build())
	solid(Vector3(HALF_WIDTH * 2.0 + 4.0, 1, NEAR - FAR + 4.0), Vector3(0, -0.5, 0))


func _build_walls() -> void:
	var length: float = NEAR - FAR + 2.0
	for side: int in [-1, 1]:
		var inner: float = side * HALF_WIDTH
		wall.box(Vector3(1, 9, length), Vector3(inner + side * 0.5, 4.5, 0))
		wall.box(Vector3(0.25, 0.5, length), Vector3(inner - side * 0.125, 0.25, 0), 0.85)
		band.box(Vector3(0.1875, 1, length), Vector3(inner - side * 0.09, 4.5, 0), 0.9, true)
		# A few stones stick out of the old wall.
		for stone: Rect2 in scatter_stones(rng, roundi(40 * look.wear)):
			var middle: Vector2 = stone.get_center()
			wall.box(Vector3(2.0 * TEXEL, stone.size.y, stone.size.x), Vector3(inner - side * TEXEL, middle.y, middle.x), rng.randf_range(0.75, 1.15))
		var z: float = NEAR - 3.3
		while z > FAR + 1.0:
			_shaft.box(Vector3(0.375, 4, 1), Vector3(inner - side * 0.1875, 2, z), 0.95, true)
			band.box(Vector3(0.5, 0.5, 1.25), Vector3(inner - side * 0.25, 0.25, z), 0.9, true)
			solid(Vector3(0.375, 4, 1), Vector3(inner - side * 0.1875, 2, z))
			for card: int in 2:
				if rng.randf() < look.hanging_rate:
					_hanging.face(Vector3(inner - side * 0.2, rng.randf_range(2.6, 5.6), z + rng.randf_range(-3.6, -1.2)), Vector3.LEFT * side, Vector3.DOWN, Vector2(3, 4))
			z -= PILLAR_STEP
		solid(Vector3(1, 12, length + 2.0), Vector3(inner + side * 0.5, 5, 0))
	for end: float in [1.0, -1.0]:
		var z: float = end * NEAR
		wall.box(Vector3(HALF_WIDTH * 2.0 + 2.0, 9, 1), Vector3(0, 4.5, z + end * 0.5))
		band.box(Vector3(HALF_WIDTH * 2.0, 1, 0.1875), Vector3(0, 4.5, z - end * 0.09), 0.9, true)
		for x: float in [-3.5, -1.5, 1.5, 3.5]:
			_shaft.box(Vector3(1, 4, 0.375), Vector3(x, 2, z - end * 0.1875), 0.95, true)
			solid(Vector3(1, 4, 0.375), Vector3(x, 2, z - end * 0.1875))
		solid(Vector3(HALF_WIDTH * 2.0 + 4.0, 12, 1), Vector3(0, 5, z + end * 0.5))


func _build_pillars() -> void:
	var z: float = NEAR - 6.0
	var index: int = 0
	while z > FAR + 5.0:
		for side: int in [-1, 1]:
			var x: float = side * PILLAR_X
			_shaft.box(Vector3(1, 4.5, 1), Vector3(x, 2.8, z), 1.0, true)
			band.box(Vector3(1.5, 0.3125, 1.5), Vector3(x, 0.156, z), 0.85, true)
			band.box(Vector3(1.25, 0.25, 1.25), Vector3(x, 0.43, z), 1.0, true)
			band.box(Vector3(1.625, 0.625, 1.625), Vector3(x, 5.35, z), 1.0, true)
			if rng.randf() < look.hanging_rate * 0.8:
				_hanging.face(Vector3(x, 3.4, z + 0.54), Vector3.BACK, Vector3.DOWN, Vector2(1.5, 3.4), 1.0, true)
			solid(Vector3(1.25, 6, 1.25), Vector3(x, 3, z))
		if look.torch_spacing > 0 and index % look.torch_spacing == 0:
			var side: int = -1 if (index / look.torch_spacing) % 2 == 0 else 1
			_torch(Vector3(side * (PILLAR_X - 0.72), 2.35, z))
		_rib(z, index == BROKEN_RIB)
		z -= PILLAR_STEP
		index += 1


## A vault rib stacked from blocks. A broken one has a hole in the middle.
func _rib(z: float, broken: bool) -> void:
	for step: int in 18:
		var x: float = -4.25 + step * 0.5
		if broken and absf(x) < BROKEN_HALF_WIDTH:
			continue
		var low: float = vault_height(absf(x) + 0.25)
		var high: float = vault_height(maxf(absf(x) - 0.25, 0.0)) + 0.5
		wall.box(Vector3(0.5, high - low, 0.75), Vector3(x, (low + high) * 0.5, z), rng.randf_range(0.7, 0.95))


## Height of the vault ribs at a distance from the middle of the hall.
static func vault_height(x: float) -> float:
	return snappedf(5.5 + sqrt(maxf(1.0 - pow(x / 4.5, 2.0), 0.0)) * 2.2, 0.125)


func _build_tombs() -> void:
	for i: int in 4:
		var at: Vector3 = Vector3((-1 if i % 2 == 0 else 1) * 5.9, 0, _tomb_z(i))
		wall.box(Vector3(1.0, 0.75, 2.25), at + Vector3.UP * 0.375, 0.9)
		band.box(Vector3(1.1875, 0.25, 2.4375), at + Vector3.UP * 0.875, 1.0, true)
		solid(Vector3(1.2, 2.0, 2.45), at)


func _tomb_z(index: int) -> float:
	return 11.3 - index * PILLAR_STEP


func _build_candles() -> void:
	for group: int in look.candle_groups:
		# Groups stand on the two sides in turn, clear of the walking path.
		var z: float = lerpf(NEAR - 2.0, FAR + 2.0, (group + 0.5) / look.candle_groups)
		var center: Vector3 = Vector3((-1 if group % 2 == 0 else 1) * 5.9, 0, z)
		var nearest: float = INF
		for tomb: int in (4 if look.tombs else 0):
			if (tomb % 2 == 0) == (center.x < 0.0) and absf(z - _tomb_z(tomb)) < absf(z - nearest):
				nearest = _tomb_z(tomb)
		if absf(z - nearest) < 1.3:
			center.y = 1.0
		for i: int in 7:
			var at: Vector3 = center + Vector3(rng.randf_range(-0.38, 0.38), 0, rng.randf_range(-0.45, 0.45))
			# A candle stands fully on the lid or fully beside the tomb, never over the edge.
			if center.y > 0.0:
				at.z = clampf(at.z, nearest - 1.1, nearest + 1.1)
			elif absf(at.z - nearest) < 1.3:
				at.z = nearest + signf(z - nearest) * 1.3
			_candle_spots.append(at)
			_candle(at, rng.randi_range(2, 6) * TEXEL)
		lamp(center + Vector3.UP * 0.8, look.torch_color, look.candle_energy, 6.0)
		embers(center + Vector3.UP * 0.35, Vector3(0.7, 0.1, 0.8), 12, 0.4, 0.025)


func _build_chandeliers() -> void:
	for i: int in look.chandeliers:
		# Halfway between two ribs, high enough to walk under.
		var center: Vector3 = Vector3(0, 4.0, NEAR - 6.0 - PILLAR_STEP * (i * 2 + 0.5))
		band.box(Vector3(2.0, 0.1875, 0.25), center, 0.9, true)
		band.box(Vector3(0.25, 0.1875, 2.0), center, 0.9, true)
		glow_box(Vector3(0.06, 5.0, 0.06), center + Vector3.UP * 2.5, Color("17140f"), 0.0)
		for arm: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
			for reach: float in [0.45, 0.9]:
				_candle(center + arm * reach + Vector3.UP * 0.09, rng.randi_range(2, 4) * TEXEL)
		# Below the wheel, so the wheel itself does not darken the floor.
		lamp(center + Vector3.DOWN * 0.3, look.torch_color, chandelier_energy, 11.0, true)


func _candle(at: Vector3, height: float) -> void:
	glow_box(Vector3(0.09, height, 0.09), at + Vector3.UP * height * 0.5, look.trim[0], 0.35)
	glow_box(Vector3(0.04, 0.08, 0.04), at + Vector3.UP * (height + 0.04), look.torch_color, 6.0)


func _torch(at: Vector3) -> void:
	var outward: float = -signf(at.x)
	glow_box(Vector3(0.35, 0.07, 0.07), at + Vector3(-outward * 0.15, -0.16, 0), Color("17140f"), 0.0)
	glow_box(Vector3(0.1, 0.34, 0.1), at + Vector3.DOWN * 0.14, Color("4a2f1a"), 0.0)
	var light: OmniLight3D = lamp(at + Vector3(outward * 0.12, 0.35, 0), look.torch_color, torch_energy, 11.0, true)
	light.omni_attenuation = 1.15
	light.light_volumetric_fog_energy = 0.6
	flicker(light)
	_torches.append(light)
	flame(at + Vector3.DOWN * 0.01, Vector2(0.42, 0.62))
	embers(at + Vector3.UP * 0.35, Vector3(0.25, 0.2, 0.25), 44, 1.1)
	smoke(at + Vector3.UP * 0.7, Vector3(0.15, 0.1, 0.15), 16, 0.9)


func lamp(at: Vector3, color: Color, energy: float, reach: float, shadow: bool = false) -> OmniLight3D:
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.shadow_enabled = shadow
	light.shadow_bias = 0.04
	light.position = at
	add_child(light)
	return light


## Makes a light burn unevenly around its present energy.
func flicker(light: OmniLight3D) -> void:
	_flickering[light] = light.light_energy


## A burning flame standing on a point.
func flame(at: Vector3, size: Vector2) -> void:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = size
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = preload("res://src/visual/pixel_flame.gdshader")
	material.set_shader_parameter(&"texels", (size * 24.0).round())
	material.set_shader_parameter(&"seed", get_child_count() * 0.37)
	material.set_shader_parameter(&"noise", _flame_noise)
	quad.material = material
	var fire: MeshInstance3D = MeshInstance3D.new()
	fire.mesh = quad
	fire.position = at + Vector3.UP * size.y * 0.5
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fire)


## Sparks that rise from a fire and swirl away.
func embers(at: Vector3, area: Vector3, count: int, speed: float, size: float = 0.045) -> void:
	var cloud: ParticleCloud = ParticleCloud.sparks(look.torch_color.lerp(Color("ff5a12"), 0.6), 4.0, Vector3.ONE * size, count, 2.4, area)
	cloud.position = at
	add_child(cloud.fly(Vector3.UP, speed, 28.0, Vector3.UP * 0.25, 1.4))


## Smoke that climbs to the vault.
func smoke(at: Vector3, area: Vector3, count: int, width: float) -> void:
	var cloud: ParticleCloud = ParticleCloud.puffs(look.smoke_color, 0.5, width, count, 4.5, area)
	cloud.position = at
	add_child(cloud.fly(Vector3.UP, 0.7, 14.0, Vector3.ZERO, 0.5))


## Soft noise for flames and glowing things.
func flame_noise() -> Texture2D:
	return _flame_noise


func _prepare_flame_noise() -> void:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.frequency = 0.035
	_flame_noise.width = 128
	_flame_noise.height = 128
	_flame_noise.seamless = true
	_flame_noise.noise = noise


func glow_box(size: Vector3, at: Vector3, color: Color, glow: float, turn: Basis = Basis.IDENTITY, shadow: bool = false) -> void:
	# Boxes of one color share a mesh, so the engine draws hundreds of candles together.
	var key: String = "%s %f" % [color.to_html(), glow]
	if not _plain_meshes.has(key):
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.albedo_color = color
		material.emission_enabled = glow > 0.0
		material.emission = color
		material.emission_energy_multiplier = glow
		var mesh: BoxMesh = BoxMesh.new()
		mesh.size = Vector3.ONE
		mesh.material = material
		_plain_meshes[key] = mesh
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = _plain_meshes[key]
	instance.transform = Transform3D(turn * Basis.from_scale(size), at)
	if not shadow:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


func solid(size: Vector3, at: Vector3) -> void:
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	var body: StaticBody3D = StaticBody3D.new()
	body.position = at
	body.add_child(collision)
	add_child(body)

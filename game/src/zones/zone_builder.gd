class_name ZoneBuilder
extends Node3D
## What every place built in the look of a zone needs: painted stone, lights, fire, air and collision.

const TEXEL: float = 1.0 / SurfacePainter.DENSITY

@export var look: ZoneLook
@export var torch_energy: float = 3.4
## Share of the light that comes and goes.
@export var torch_flicker: float = 0.44
@export var mist_speed: float = 0.025

## Features add their blocks to these, so they share the textures of the place.
var painter: SurfacePainter
var wall: PaintedMeshBuilder
var band: PaintedMeshBuilder
var shaft: PaintedMeshBuilder
var hanging: PaintedMeshBuilder
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _torches: Array[OmniLight3D] = []
var _flicker: FastNoiseLite = FastNoiseLite.new()
var _flame_noise: NoiseTexture2D = NoiseTexture2D.new()
var _clock: float = 0.0
var _plain_meshes: Dictionary[String, BoxMesh] = {}
var _flickering: Dictionary[OmniLight3D, float] = {}


## Paints the textures. Returns false, with an error, if the look has mistakes.
func prepare(random_seed: int) -> bool:
	var mistakes: Array[String] = []
	if look == null:
		mistakes.append("no look is set")
	else:
		mistakes = look.problems()
	if not mistakes.is_empty():
		push_error("Zone hall cannot be built: %s" % ", ".join(mistakes))
		return false
	rng.seed = random_seed
	_flicker.frequency = 0.9
	_prepare_flame_noise()
	painter = SurfacePainter.new(look)
	wall = PaintedMeshBuilder.new(painter.masonry(look.wall, look.wall_rows, look.wall_widths, 46, 26))
	band = PaintedMeshBuilder.new(painter.carved_band())
	shaft = PaintedMeshBuilder.new(painter.carved_shaft())
	hanging = PaintedMeshBuilder.new(painter.hanging())
	return true


## Takes over the textures of another place instead of painting them again.
func prepare_like(other: ZoneBuilder, random_seed: int) -> void:
	look = other.look
	torch_energy = other.torch_energy
	torch_flicker = other.torch_flicker
	rng.seed = random_seed
	_flicker.frequency = 0.9
	_flame_noise = other._flame_noise
	_plain_meshes = other._plain_meshes
	painter = other.painter
	wall = PaintedMeshBuilder.new(other.wall.texture())
	band = PaintedMeshBuilder.new(other.band.texture())
	shaft = PaintedMeshBuilder.new(other.shaft.texture())
	hanging = PaintedMeshBuilder.new(other.hanging.texture())


## Adds everything that was collected in the painted blocks.
func finish() -> void:
	if not wall.is_empty():
		add_child(wall.build(1.0 - 0.35 * look.wetness))
	for blocks: PaintedMeshBuilder in [band, shaft]:
		if not blocks.is_empty():
			add_child(blocks.build())
	if not hanging.is_empty():
		add_child(hanging.build(1.0, true))


func torch_count() -> int:
	return _torches.size()


func build_environment() -> void:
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


func _process(delta: float) -> void:
	_clock += delta
	var row: float = 0.0
	for light: OmniLight3D in _flickering:
		light.light_energy = _flickering[light] * (1.0 + _flicker.get_noise_2d(_clock * 6.0, row) * torch_flicker)
		row += 40.0


## A torch on a wall or pillar. outward points away from it.
func torch(at: Vector3, outward: Vector3, shadow: bool = true) -> void:
	var turn: Basis = Basis(Vector3.UP, atan2(-outward.z, outward.x))
	glow_box(Vector3(0.35, 0.07, 0.07), at - outward * 0.15 + Vector3.DOWN * 0.16, Color("17140f"), 0.0, turn)
	glow_box(Vector3(0.1, 0.34, 0.1), at + Vector3.DOWN * 0.14, Color("4a2f1a"), 0.0)
	var light: OmniLight3D = lamp(at + outward * 0.12 + Vector3.UP * 0.35, look.torch_color, torch_energy, 11.0, shadow)
	light.omni_attenuation = 1.15
	light.light_volumetric_fog_energy = 0.6
	flicker(light)
	_torches.append(light)
	flame(at + Vector3.DOWN * 0.01, Vector2(0.42, 0.62))
	embers(at + Vector3.UP * 0.35, Vector3(0.25, 0.2, 0.25), 44, 1.1)
	smoke(at + Vector3.UP * 0.7, Vector3(0.15, 0.1, 0.15), 16, 0.9)


func candle(at: Vector3, height: float) -> void:
	glow_box(Vector3(0.09, height, 0.09), at + Vector3.UP * height * 0.5, look.trim[0], 0.35)
	glow_box(Vector3(0.04, 0.08, 0.04), at + Vector3.UP * (height + 0.04), look.torch_color, 6.0)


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


func glow_box(size: Vector3, at: Vector3, color: Color, glow: float, turn: Basis = Basis.IDENTITY, shadow: bool = false) -> MeshInstance3D:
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
	return instance


func solid(size: Vector3, at: Vector3) -> void:
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	var body: StaticBody3D = StaticBody3D.new()
	body.position = at
	body.add_child(collision)
	add_child(body)

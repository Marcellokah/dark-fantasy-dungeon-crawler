class_name DriftFeature
extends ZoneFeature
## Tiny cubes in the air: rising embers, falling snow or floating spores.

@export var color: Color = Color.WHITE
@export var glow: float = 1.0
@export var direction: Vector3 = Vector3.UP
@export var speed: float = 0.4
@export var size: float = 0.03
@export var amount: int = 240


func build(hall: ZoneHall) -> void:
	var motion: ParticleProcessMaterial = ParticleProcessMaterial.new()
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	motion.emission_box_extents = Vector3(ZoneHall.HALF_WIDTH - 0.5, 3.0, (ZoneHall.NEAR - ZoneHall.FAR) * 0.5)
	motion.direction = direction
	motion.spread = 25.0
	motion.gravity = Vector3.ZERO
	motion.initial_velocity_min = speed * 0.5
	motion.initial_velocity_max = speed
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(color.r * glow, color.g * glow, color.b * glow)
	# Cubes right before the eye would cover half the picture.
	material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	material.distance_fade_min_distance = 1.2
	material.distance_fade_max_distance = 2.5
	var cube: BoxMesh = BoxMesh.new()
	cube.size = Vector3.ONE * size
	cube.material = material
	var drift: GPUParticles3D = GPUParticles3D.new()
	drift.amount = amount
	drift.lifetime = 8.0
	drift.preprocess = 8.0
	drift.process_material = motion
	drift.draw_pass_1 = cube
	drift.position.y = 3.0
	drift.visibility_aabb = AABB(Vector3(-10, -6, -24), Vector3(20, 14, 48))
	drift.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hall.add_child(drift)

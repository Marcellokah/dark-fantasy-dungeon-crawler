class_name DriftFeature
extends ZoneFeature
## Tiny cubes in the air of the whole hall: embers, snow, spores, dust or dripping water.

@export var color: Color = Color.WHITE
@export var glow: float = 1.0
@export var direction: Vector3 = Vector3.UP
@export var speed: float = 0.4
@export var size: float = 0.03
## Height of a cube compared to its width. Drops are long, flakes are flat.
@export var stretch: float = 1.0
@export var amount: int = 240
@export var lifetime: float = 8.0
@export var turbulence: float = 0.6


func build(hall: ZoneHall) -> void:
	build_air(hall, Vector3(ZoneHall.HALF_WIDTH * 2.0 - 1.0, 6.0, ZoneHall.NEAR - ZoneHall.FAR), Vector3.UP * 3.0)


func build_air(hall: ZoneBuilder, area: Vector3, center: Vector3) -> void:
	var drift: ParticleCloud = ParticleCloud.sparks(color, glow, Vector3(size, size * stretch, size), amount, lifetime, area)
	drift.fly(direction, speed, 25.0 if turbulence > 0.0 else 2.0, Vector3.ZERO, turbulence)
	drift.position = center
	hall.add_child(drift)

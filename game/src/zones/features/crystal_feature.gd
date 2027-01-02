class_name CrystalFeature
extends ZoneFeature
## Clusters of faintly glowing crystals that show the way but light almost nothing.

@export var color: Color = Color("7a3fd0")
@export var glow: float = 1.1
@export var light_energy: float = 0.7
@export_range(1, 24) var clusters: int = 14


func build(hall: ZoneHall) -> void:
	for i: int in clusters:
		var side: int = -1 if i % 2 == 0 else 1
		var high: bool = i % 5 == 4
		var at: Vector3 = Vector3(side * hall.rng.randf_range(5.7, 6.6), 0.0, lerpf(ZoneHall.NEAR - 1.5, ZoneHall.FAR + 1.5, (i + 0.5) / clusters))
		if high:
			at = Vector3(side * (ZoneHall.HALF_WIDTH - 0.1), hall.rng.randf_range(2.6, 3.8), at.z)
		for shard: int in hall.rng.randi_range(5, 9):
			var length: float = hall.rng.randf_range(0.3, 1.1)
			var lean: Basis = Basis(Vector3.UP, hall.rng.randf() * TAU) * Basis(Vector3.RIGHT, hall.rng.randf_range(0.1, 0.8))
			if high:
				lean = Basis(Vector3.BACK, side * hall.rng.randf_range(0.9, 1.9)) * Basis(Vector3.RIGHT, hall.rng.randf_range(-0.6, 0.6))
			var width: float = length * 0.2
			var tone: Color = color.lightened(hall.rng.randf() * 0.25)
			hall.glow_box(Vector3(width, length, width), at + lean * Vector3(0, length * 0.45, 0), tone, glow, lean)
			hall.glow_box(Vector3(width * 0.55, length * 0.25, width * 0.55), at + lean * Vector3(0, length * 1.02, 0), tone.lightened(0.3), glow * 1.6, lean)
		hall.lamp(at + Vector3(-side * 0.5, 0.6, 0), color, light_energy, 3.5)

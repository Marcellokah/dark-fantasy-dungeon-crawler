class_name CrystalFeature
extends ZoneFeature
## Clusters of glowing crystals that color the dark around them but never light up the hall.

@export var color: Color = Color("7a3fd0")
@export var glow: float = 1.7
@export var light_energy: float = 1.0
@export var reach: float = 4.6
## Share of the light that also colors the mist.
@export var haze: float = 2.5
@export_range(1, 48) var clusters: int = 32


func build(hall: ZoneHall) -> void:
	for i: int in clusters:
		var side: int = -1 if i % 2 == 0 else 1
		var high: bool = i % 5 == 4
		var at: Vector3 = Vector3(side * hall.rng.randf_range(5.7, 6.6), 0.0, lerpf(ZoneHall.NEAR - 1.5, ZoneHall.FAR + 1.5, (i + 0.5) / clusters))
		if high:
			at = Vector3(side * (ZoneHall.HALF_WIDTH - 0.1), hall.rng.randf_range(2.6, 3.8), at.z)
		_cluster(hall, at, side, high)


func has_piece() -> bool:
	return true


func build_piece(niche: ZoneBuilder, _index: int) -> void:
	for z: float in [-1.7, 0.1, 1.6]:
		_cluster(niche, Vector3(-niche.rng.randf_range(6.0, 6.6), 0, z), -1, false)
	_cluster(niche, Vector3(-(ZoneHall.HALF_WIDTH - 0.1), niche.rng.randf_range(2.6, 3.8), 0.8), -1, true)


func _cluster(hall: ZoneBuilder, at: Vector3, side: int, high: bool) -> void:
	for shard: int in hall.rng.randi_range(5, 9):
		var length: float = hall.rng.randf_range(0.3, 1.1)
		var lean: Basis = Basis(Vector3.UP, hall.rng.randf() * TAU) * Basis(Vector3.RIGHT, hall.rng.randf_range(0.1, 0.8))
		if high:
			lean = Basis(Vector3.BACK, side * hall.rng.randf_range(0.9, 1.9)) * Basis(Vector3.RIGHT, hall.rng.randf_range(-0.6, 0.6))
		var width: float = length * 0.2
		var tone: Color = color.lightened(hall.rng.randf() * 0.25)
		hall.glow_box(Vector3(width, length, width), at + lean * Vector3(0, length * 0.45, 0), tone, glow, lean)
		hall.glow_box(Vector3(width * 0.55, length * 0.25, width * 0.55), at + lean * Vector3(0, length * 1.02, 0), tone.lightened(0.3), glow * 1.6, lean)
	var light: OmniLight3D = hall.lamp(at + Vector3(-side * 0.5, 0.6, 0), color, light_energy, reach)
	light.light_volumetric_fog_energy = haze
	var motes: ParticleCloud = ParticleCloud.sparks(color.lightened(0.2), glow * 1.3, Vector3.ONE * 0.025, 14, 5.0, Vector3(1.0, 0.8, 1.0))
	motes.position = at + Vector3(-side * 0.3, 0.6, 0)
	hall.add_child(motes.fly(Vector3.UP, 0.25, 60.0, Vector3.ZERO, 0.6))

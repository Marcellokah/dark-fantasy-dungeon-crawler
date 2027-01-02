class_name MineFeature
extends ZoneFeature
## Rails along the hall and the lanterns of the two players, the only real light.

@export var lantern_color: Color = Color("ffcf8a")
@export var lantern_energy: float = 4.5
@export var lantern_reach: float = 10.0
## Low, so the lanterns do not turn the mist into a bright cloud.
@export var lantern_haze: float = 0.35
@export var rust: Color = Color("5a3a28")
@export var wood: Color = Color("33261b")


func build(hall: ZoneHall) -> void:
	for i: int in int((ZoneHall.NEAR - ZoneHall.FAR - 2.0) / 0.8):
		hall.glow_box(Vector3(1.7, 0.06, 0.25), Vector3(0, 0.03, ZoneHall.NEAR - 1.0 - i * 0.8), wood.darkened(hall.rng.randf() * 0.3), 0.0)
	for side: int in [-1, 1]:
		hall.glow_box(Vector3(0.08, 0.1, ZoneHall.NEAR - ZoneHall.FAR - 1.0), Vector3(side * 0.55, 0.11, 0), rust, 0.0)
	# The lanterns stand at the starting places until there are players to carry them.
	for spawn: Node in hall.find_children("Spawn*", "Marker3D", false, false):
		var at: Vector3 = (spawn as Marker3D).position
		at.x += signf(at.x) * 0.7
		hall.glow_box(Vector3(0.3, 0.06, 0.3), at + Vector3.UP * 0.03, Color("17140f"), 0.0)
		hall.glow_box(Vector3(0.2, 0.3, 0.2), at + Vector3.UP * 0.21, lantern_color, 4.0)
		hall.glow_box(Vector3(0.3, 0.06, 0.3), at + Vector3.UP * 0.39, Color("17140f"), 0.0)
		var light: OmniLight3D = hall.lamp(at + Vector3.UP * 0.9, lantern_color, lantern_energy, lantern_reach, true)
		light.light_volumetric_fog_energy = lantern_haze
		hall.flicker(light)

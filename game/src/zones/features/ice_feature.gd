class_name IceFeature
extends ZoneFeature
## Icicles everywhere, and prisoners frozen into blocks of ice.

@export var ice: Color = Color("a9c8dc")
@export var skin: Color = Color("0c1116")
@export var backlight: float = 2.2
@export_range(0.0, 1.0) var clearness: float = 0.74
## Every n-th wall section holds a frozen prisoner.
@export_range(2, 6) var prisoner_every: int = 2


func build(hall: ZoneHall) -> void:
	for side: int in [-1, 1]:
		for i: int in 60:
			_icicle(hall, Vector3(side * (ZoneHall.HALF_WIDTH - 0.13), 4.0, hall.rng.randf_range(ZoneHall.FAR + 0.3, ZoneHall.NEAR - 0.3)), hall.rng.randf_range(0.2, 0.9))
		for bay: int in ZoneHall.BAYS:
			for i: int in 7:
				var at: Vector3 = Vector3(side * ZoneHall.PILLAR_X + hall.rng.randf_range(-0.75, 0.75), 5.04, ZoneHall.bay_z(bay) + [-0.74, 0.74][i % 2])
				_icicle(hall, at, hall.rng.randf_range(0.3, 1.2))
			if (bay + (1 if side < 0 else 0)) % prisoner_every == 0:
				_prisoner(hall, Vector3(side * 6.0, 0, ZoneHall.bay_z(bay)), -side)


func has_piece() -> bool:
	return true


func build_piece(niche: ZoneBuilder, _index: int) -> void:
	_prisoner(niche, Vector3(-6.0, 0, 0), 1)
	for i: int in 9:
		_icicle(niche, Vector3(-(ZoneHall.HALF_WIDTH - 0.13), 4.0, niche.rng.randf_range(-2.3, 2.3)), niche.rng.randf_range(0.2, 0.9))


func _icicle(hall: ZoneBuilder, top: Vector3, length: float) -> void:
	for step: int in 3:
		var width: float = 0.13 - step * 0.04
		hall.glow_box(Vector3(width, length / 3.0, width), top + Vector3.DOWN * length * (step + 0.5) / 3.0, ice.darkened(step * 0.08), 0.08)


func _prisoner(hall: ZoneBuilder, at: Vector3, facing: int) -> void:
	# Hands on the ice, head low.
	var parts: Dictionary[Vector3, Vector3] = {
		Vector3(0, 0.4, 0.14): Vector3(0.18, 0.8, 0.18), Vector3(0, 0.4, -0.14): Vector3(0.18, 0.8, 0.18),
		Vector3(0, 1.1, 0): Vector3(0.28, 0.65, 0.5), Vector3(0.1, 1.6, 0): Vector3(0.3, 0.32, 0.3),
		Vector3(0.28, 1.35, 0.3): Vector3(0.5, 0.14, 0.14), Vector3(0.28, 1.25, -0.3): Vector3(0.5, 0.14, 0.14),
	}
	for offset: Vector3 in parts:
		hall.glow_box(parts[offset], at + Vector3(offset.x * facing, offset.y + 0.1, offset.z), skin, 0.0)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(ice, 1.0 - clearness)
	material.roughness = 0.15
	for block: Array in [[Vector3(1.3, 2.0, 1.3), 1.0], [Vector3(1.0, 0.35, 0.9), 2.17]]:
		var mesh: BoxMesh = BoxMesh.new()
		mesh.size = block[0]
		mesh.material = material
		var instance: MeshInstance3D = MeshInstance3D.new()
		instance.mesh = mesh
		instance.position = at + Vector3.UP * (block[1] as float)
		hall.add_child(instance)
	# A faint light behind the body turns it into a dark shape.
	hall.lamp(at + Vector3(-facing * 0.5, 1.3, 0), ice, backlight, 2.6)
	hall.solid(Vector3(1.3, 4.6, 1.3), at)

class_name GrateFeature
extends ZoneFeature
## Rusty bars in the wall sections, either over an outlet with falling water or closing a cell.

@export var bars: Color = Color("7a4428")
@export var falling_water: bool = true
@export var water: Color = Color("3a5c4c")
@export var foam: Color = Color("a8c8b4")
## Every n-th wall section gets a grate.
@export_range(1, 4) var spacing: int = 2
@export var height: float = 2.25


func build(hall: ZoneHall) -> void:
	for bay: int in ZoneHall.BAYS:
		for side: int in [-1, 1]:
			if (bay + (0 if side < 0 else 1)) % spacing != 0:
				continue
			_grate(hall, side, ZoneHall.bay_z(bay))


func has_piece() -> bool:
	return true


func build_piece(niche: ZoneBuilder, _index: int) -> void:
	_grate(niche, -1, 0.0)
	if falling_water:
		WaterFeature.pool(niche, WaterFeature.surface(water.darkened(0.3), 0.35), Vector2(2, 5), Vector3(-6, WaterFeature.LEVEL, 0))


func _grate(hall: ZoneBuilder, side: int, z: float) -> void:
	var x: float = side * (ZoneHall.HALF_WIDTH - 0.2)
	var bottom: float = 1.2 if falling_water else 0.0
	var middle: float = bottom + height * 0.5
	hall.glow_box(Vector3(0.05, height, 2.5), Vector3(side * (ZoneHall.HALF_WIDTH - 0.15), middle, z), Color("050505"), 0.0)
	for end: int in [-1, 1]:
		hall.band.box(Vector3(0.375, height + 0.25, 0.25), Vector3(x, middle, z + end * 1.35), 0.8, true)
	hall.band.box(Vector3(0.375, 0.3125, 2.95), Vector3(x, bottom + height + 0.15, z), 0.9, true)
	for i: int in 7:
		# A bent or missing bar here and there.
		if hall.rng.randf() < 0.12:
			continue
		hall.glow_box(Vector3(0.09, height, 0.09), Vector3(x - side * 0.05, middle, z - 1.05 + i * 0.35), bars.darkened(hall.rng.randf() * 0.3), 0.0, Basis.IDENTITY, true)
	for row: float in [0.3, 0.75]:
		hall.glow_box(Vector3(0.1, 0.1, 2.4), Vector3(x - side * 0.05, bottom + height * row, z), bars.darkened(0.15), 0.0)
	hall.solid(Vector3(0.4, bottom + height, 2.95), Vector3(x, (bottom + height) * 0.5, z))
	if falling_water:
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = WaterFeature.SURFACE
		material.set_shader_parameter(&"color", water)
		material.set_shader_parameter(&"falling", 1.0)
		var mesh: BoxMesh = BoxMesh.new()
		mesh.size = Vector3(0.08, 1.35, 1.9)
		mesh.material = material
		var sheet: MeshInstance3D = MeshInstance3D.new()
		sheet.mesh = mesh
		sheet.position = Vector3(x - side * 0.2, 0.67, z)
		hall.add_child(sheet)
		_spray(hall, Vector3(x - side * 0.35, WaterFeature.LEVEL, z))


## Drops thrown up where the water lands, and the cloud over them.
func _spray(hall: ZoneBuilder, at: Vector3) -> void:
	var drops: ParticleCloud = ParticleCloud.sparks(foam, 1.0, Vector3(0.045, 0.07, 0.045), 260, 0.7, Vector3(0.2, 0.05, 1.9))
	drops.position = at
	hall.add_child(drops.fly(Vector3.UP, 2.8, 42.0, Vector3.DOWN * 9.8))
	var cloud: ParticleCloud = ParticleCloud.puffs(water.lightened(0.3), 0.45, 1.4, 34, 3.0, Vector3(0.5, 0.1, 2.0))
	cloud.position = at + Vector3.UP * 0.2
	hall.add_child(cloud.fly(Vector3.UP, 0.5, 60.0, Vector3.ZERO, 0.4))

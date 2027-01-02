class_name GrateFeature
extends ZoneFeature
## Rusty bars in the wall sections, either over an outlet with falling water or closing a cell.

@export var bars: Color = Color("7a4428")
@export var falling_water: bool = true
@export var water: Color = Color("3a5c4c")
## Every n-th wall section gets a grate.
@export_range(1, 4) var spacing: int = 2
@export var height: float = 2.25


func build(hall: ZoneHall) -> void:
	for bay: int in ZoneHall.BAYS:
		for side: int in [-1, 1]:
			if (bay + (0 if side < 0 else 1)) % spacing != 0:
				continue
			_grate(hall, side, ZoneHall.bay_z(bay))


func _grate(hall: ZoneHall, side: int, z: float) -> void:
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

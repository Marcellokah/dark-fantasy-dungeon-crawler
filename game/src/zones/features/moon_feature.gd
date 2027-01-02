class_name MoonFeature
extends ZoneFeature
## Cold beams falling through narrow windows high in one wall.

@export var color: Color = Color("a8c4ec")
@export var energy: float = 16.0
## Low enough to see an enemy through the beam.
@export var haze: float = 2.2
@export_range(1, ZoneHall.BAYS) var beams: int = 4


func build(hall: ZoneHall) -> void:
	for i: int in beams:
		# Halfway between two pillars, so nothing cuts the beam.
		var z: float = ZoneHall.bay_z(i) - ZoneHall.PILLAR_STEP * 0.5
		var from: Vector3 = Vector3(ZoneHall.HALF_WIDTH - 0.3, 7.6, z)
		_beam(hall, from, Vector3(-2.2, 0, z), 1)


func has_piece() -> bool:
	return true


func build_piece(niche: ZoneBuilder, _index: int) -> void:
	_beam(niche, Vector3(-(ZoneHall.HALF_WIDTH - 0.3), 7.6, 0), Vector3(1.0, 0, 0), -1)


func _beam(hall: ZoneBuilder, from: Vector3, to: Vector3, side: int) -> void:
	hall.glow_box(Vector3(0.1, 1.5, 0.5), from + Vector3(side * 0.28, -0.2, 0), color, 2.5)
	hall.glow_box(Vector3(0.14, 1.5, 0.06), from + Vector3(side * 0.24, -0.2, 0), Color("0c0f13"), 0.0)
	var beam: SpotLight3D = SpotLight3D.new()
	beam.light_color = color
	beam.light_energy = energy
	beam.light_volumetric_fog_energy = haze
	beam.spot_range = 16.0
	beam.spot_angle = 13.0
	beam.shadow_enabled = true
	beam.transform = Transform3D(Basis.looking_at(to - from), from)
	hall.add_child(beam)

class_name BookshelfFeature
extends ZoneFeature
## Tall shelves along the walls. Some still burn, and glowing pages lie on the floor.

@export var covers: PackedColorArray = [Color("4a2a22"), Color("2e2a26"), Color("5a4a34"), Color("3a3a30"), Color("6b5a40")]
@export var wood: PackedColorArray = [Color("3a2c22"), Color("1c1511")]
@export var ember: Color = Color("ff6a1e")
@export var page: Color = Color("b9a47c")
## Every n-th shelf is on fire.
@export_range(1, 6) var burning_every: int = 3
## Paler than the embers, because old wood swallows everything but red.
@export var light: Color = Color("ffcf9c")
@export var energy: float = 6.0


func build(hall: ZoneHall) -> void:
	var shelves: PaintedMeshBuilder = PaintedMeshBuilder.new(hall.painter.books(covers, wood))
	var index: int = 0
	for bay: int in ZoneHall.BAYS:
		for side: int in [-1, 1]:
			var z: float = ZoneHall.bay_z(bay)
			var x: float = side * (ZoneHall.HALF_WIDTH - 0.35)
			_shelf(hall, shelves, x, z)
			if index % burning_every == 0:
				_burn(hall, side, z)
			index += 1
	hall.add_child(shelves.build())
	for i: int in 46:
		var at: Vector3 = Vector3(hall.rng.randf_range(-4.8, 4.8), 0.045, hall.rng.randf_range(ZoneHall.FAR + 1, ZoneHall.NEAR - 1))
		var glowing: bool = i % 3 == 0
		var turn: Basis = Basis(Vector3.UP, hall.rng.randf() * TAU)
		hall.glow_box(Vector3(0.22, 0.015, 0.3), at, page if not glowing else page.darkened(0.6), 0.0, turn)
		if glowing:
			hall.glow_box(Vector3(0.22, 0.018, 0.06), at + turn * Vector3(0, 0, 0.15), ember, 3.0, turn)


func has_piece() -> bool:
	return true


func build_piece(niche: ZoneBuilder, index: int) -> void:
	var shelves: PaintedMeshBuilder = PaintedMeshBuilder.new(niche.painter.books(covers, wood))
	_shelf(niche, shelves, -(ZoneHall.HALF_WIDTH - 0.35), 0.0)
	niche.add_child(shelves.build())
	if index % burning_every == 0:
		_burn(niche, -1, 0.0)


func _shelf(hall: ZoneBuilder, shelves: PaintedMeshBuilder, x: float, z: float) -> void:
	shelves.box(Vector3(0.6, 4.0, 4.0), Vector3(x, 2.0, z), 1.0, true)
	for end: int in [-1, 1]:
		hall.glow_box(Vector3(0.75, 4.2, 0.14), Vector3(x, 2.1, z + end * 2.05), wood[0], 0.0, Basis.IDENTITY, true)
	hall.glow_box(Vector3(0.8, 0.16, 4.3), Vector3(x, 4.08, z), wood[0], 0.0)
	hall.solid(Vector3(0.7, 5, 4.2), Vector3(x, 2.5, z))


func _burn(hall: ZoneBuilder, side: int, z: float) -> void:
	var front: float = side * (ZoneHall.HALF_WIDTH - 0.68)
	for i: int in 9:
		var row: int = hall.rng.randi_range(0, 4)
		hall.glow_box(Vector3(0.05, 0.12, hall.rng.randf_range(0.2, 0.7)), Vector3(front, 0.28 + row * 0.75, z + hall.rng.randf_range(-1.6, 1.6)), ember, 2.5)
	for i: int in 5:
		var size: float = hall.rng.randf_range(0.6, 1.3)
		hall.flame(Vector3(front - side * 0.1, 0.24 + hall.rng.randi_range(0, 4) * 0.75, z - 1.4 + i * 0.7), Vector2(size * 0.7, size))
	hall.embers(Vector3(front - side * 0.3, 2.0, z), Vector3(0.4, 3.4, 3.4), 260, 1.5, 0.05)
	hall.smoke(Vector3(front - side * 0.4, 3.2, z), Vector3(0.4, 1.5, 3.2), 34, 1.7)
	hall.flicker(hall.lamp(Vector3(front - side * 0.7, 1.9, z), light, energy, 12.0, true))

class_name FurnaceFeature
extends ZoneFeature
## Brick furnaces with an open mouth, and copper cauldrons opposite them.

@export var fire: Color = Color("ff7a24")
@export var copper: PackedColorArray = [Color("a8582c"), Color("7c3d20"), Color("4f2716")]
@export var fat: Color = Color("c78a2e")
## Paler than the fire, because brown stone swallows everything but red.
@export var light: Color = Color("ffc48a")
@export var energy: float = 6.5


func build(hall: ZoneHall) -> void:
	for bay: int in ZoneHall.BAYS:
		var side: int = -1 if bay % 2 == 0 else 1
		_furnace(hall, side, ZoneHall.bay_z(bay))
		_cauldron(hall, Vector3(-side * 6.0, 0, ZoneHall.bay_z(bay)))


func has_piece() -> bool:
	return true


func build_piece(niche: ZoneBuilder, index: int) -> void:
	if index % 2 == 0:
		_furnace(niche, -1, 0.0)
	else:
		_cauldron(niche, Vector3(-6.0, 0, 0))


func _furnace(hall: ZoneBuilder, side: int, z: float) -> void:
	var x: float = side * 6.3
	var front: float = x - side * 0.7
	# Two legs and a lintel leave the mouth open.
	for end: int in [-1, 1]:
		hall.wall.box(Vector3(1.4, 1.5, 0.75), Vector3(x, 0.75, z + end * 1.0), 0.9)
	hall.wall.box(Vector3(1.4, 0.75, 2.75), Vector3(x, 1.875, z), 0.85)
	hall.band.box(Vector3(1.6, 0.25, 3.0), Vector3(x, 2.375, z), 0.9, true)
	hall.wall.box(Vector3(0.9, 4.5, 1.25), Vector3(x + side * 0.2, 4.7, z), 0.7)
	hall.glow_box(Vector3(0.1, 1.4, 1.25), Vector3(x + side * 0.3, 0.7, z), fire.darkened(0.55), 0.6)
	hall.glow_box(Vector3(1.0, 0.16, 1.2), Vector3(x, 0.08, z), fire, 2.5)
	for i: int in 3:
		hall.flame(Vector3(x - side * 0.15, 0.15, z - 0.35 + i * 0.35), Vector2(0.6, hall.rng.randf_range(0.7, 1.1)))
	hall.flicker(hall.lamp(Vector3(front - side * 0.35, 0.9, z), light, energy, 12.0, true))
	hall.embers(Vector3(front - side * 0.1, 0.6, z), Vector3(0.5, 0.8, 1.1), 170, 1.7, 0.05)
	hall.smoke(Vector3(front - side * 0.1, 1.7, z), Vector3(0.3, 0.2, 1.2), 22, 1.3)
	hall.solid(Vector3(1.4, 5, 2.75), Vector3(x, 2.5, z))


func _cauldron(hall: ZoneBuilder, at: Vector3) -> void:
	# Shared soot and polish come from one painted texture.
	var metal: PaintedMeshBuilder = PaintedMeshBuilder.new(hall.painter.blotches(copper))
	var layers: Array[Vector2] = [Vector2(0.9, 0.3), Vector2(1.25, 0.3), Vector2(1.35, 0.35), Vector2(1.2, 0.15)]
	var y: float = 0.2
	for i: int in layers.size():
		metal.box(Vector3(layers[i].x, layers[i].y, layers[i].x), at + Vector3.UP * (y + layers[i].y * 0.5), [0.7, 0.9, 1.0, 1.2][i])
		y += layers[i].y
	hall.add_child(metal.build(0.45))
	hall.glow_box(Vector3(1.0, 0.04, 1.0), at + Vector3.UP * y, fat, 0.5)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		hall.glow_box(Vector3(0.14, 0.3, 0.14), at + Vector3(corner.x * 0.35, 0.15, corner.y * 0.35), copper[2], 0.0)
	# Fat steams over the cauldron.
	var steam: ParticleCloud = ParticleCloud.puffs(fat.darkened(0.55), 0.3, 1.0, 14, 3.5, Vector3(0.8, 0.1, 0.8))
	steam.position = at + Vector3.UP * (y + 0.1)
	hall.add_child(steam.fly(Vector3.UP, 0.5, 12.0, Vector3.ZERO, 0.4))
	hall.solid(Vector3(1.35, 2.6, 1.35), at)

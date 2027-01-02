class_name RoomView
extends ZoneBuilder
## Builds a generated room in the look of a zone, with collision. One cell of the plan is one metre.
## The entrance is at z = 0 and the room stretches towards -z, its middle line is at x = 0.

const WALL_HEIGHT: float = 9.0
## Stone below the lowest floor.
const FOUNDATION: float = 1.0
const STEPS: int = 4
## How far the columns stick out of the wall.
const COLUMN_DEPTH: float = 0.375
const _HALF: Vector2 = Vector2(0.5, 0.5)

@export_range(0, 12) var max_niches: int = 6
## Distance between two columns on a wall, in metres.
@export_range(2.0, 20.0, 0.5) var column_step: float = 5.0
## Lamps with shadows are expensive, the others only shine.
@export_range(0, 20) var shadow_torches: int = 6
@export_range(0, 40) var max_torches: int = 12
## In zones without torches, candles burn at every column with this spacing. 0 means none.
@export_range(0, 6) var candle_spacing: int = 2
@export var candle_light: float = 1.6
@export var exit_color: Color = Color("ffd9a0")
@export var exit_energy: float = 3.0
## When the last enemy is dead, the exits shine this many times brighter.
@export var exit_flare: float = 3.0
@export_group("Preview")
## Without a game around it, the scene shows the room of this run.
@export var preview_seed: int = 1
@export_range(0, 2) var preview_area: int = 0
@export_range(0, 7) var preview_room: int = 1

var shape: RoomShape
var _layout: RoomLayout
var _plants: Array[Vector2i] = []
var _exit_lights: Array[OmniLight3D] = []
var _body: StaticBody3D


func _ready() -> void:
	if get_parent() == get_tree().root:
		show_preview()
	elif has_node(^"Preview"):
		# In the game the players have their own camera.
		get_node(^"Preview").free()


## Builds the room. random_seed changes the small details, the niches and the columns on the walls, and with
## them a little of the collision: everybody who plays together needs the same one. The floor plan stays.
func build(zone: ZoneLook, room: GeneratedRoom, random_seed: int) -> void:
	if not _is_new():
		return
	look = zone
	if not prepare(random_seed):
		return
	_layout = room.layout
	_plants = room.placement.plants
	shape = RoomShape.new(room, max_niches, rng)
	build_collision()
	build_environment()
	_build_air()
	_build_floor()
	_build_walls()
	_build_ruins()
	_build_ledges()
	_build_niches()
	_build_landmark()
	_build_cover()
	_build_doors()
	finish()


## Only what one bumps into. For tests, and for computers that show nothing.
func build_solids(room: GeneratedRoom, random_seed: int) -> void:
	if not _is_new():
		return
	_layout = room.layout
	_plants = room.placement.plants
	rng.seed = random_seed
	shape = RoomShape.new(room, max_niches, rng)
	build_collision()


func _is_new() -> bool:
	if shape != null:
		push_error("This room is already built. Every room needs its own RoomView.")
	return shape == null


## The exits flare up: the way on is open.
func flare_exits() -> void:
	for light: OmniLight3D in _exit_lights:
		create_tween().tween_property(light, ^"light_energy", exit_energy * exit_flare, 0.6)


func exit_lights() -> Array[OmniLight3D]:
	return _exit_lights


## A point of the floor plan in the world, standing on the floor.
func to_world(point: Vector2) -> Vector3:
	return at_height(point, _layout.height(point))


func at_height(point: Vector2, height: float) -> Vector3:
	return Vector3(point.x - _layout.size.x * 0.5, height, -point.y)


## The middle of a door on the floor. Its z axis points into the room.
func door_transform(door: RoomLayout.Doorway) -> Transform3D:
	var inward: Vector3 = -_direction(door.direction)
	var middle: Vector3 = to_world(Vector2(door.cell) + _HALF)
	return Transform3D(Basis(Vector3.UP, atan2(inward.x, inward.z)), middle - inward * 0.5)


func show_preview() -> void:
	var run: RunPlan = RunPlan.new(preload("res://src/run/run_rules.tres"), preview_seed)
	var generator: RoomGenerator = RoomGenerator.new(run, preload("res://src/rooms/encounter_rules.tres"),
		preload("res://src/rooms/layout_rules.tres"), preload("res://src/rooms/placement_rules.tres"))
	var pool: Array[EnemyKind] = []
	for points: int in [1, 2, 3]:
		var kind: EnemyKind = EnemyKind.new()
		kind.points = points
		pool.append(kind)
	if run.rooms(preview_area)[preview_room] > RunRules.Room.ELITE:
		push_warning("Room %d of area %d is not a fighting room" % [preview_room, preview_area])
		return
	build(look, generator.generate(preview_area, preview_room, 0, false, 1, pool), preview_seed)
	var camera: Camera3D = get_node_or_null(^"Preview/Camera") as Camera3D
	if camera != null:
		# What somebody sees who has just come in.
		var eye: Vector3 = door_transform(_layout.entrance) * Vector3(0, 1.75, 1.0)
		var ahead: Vector3 = to_world(Vector2(_layout.exits[0].cell + _layout.exits[1].cell) * 0.5 + _HALF)
		camera.transform = Transform3D(Basis.looking_at(Vector3(ahead.x - eye.x, -0.4, ahead.z - eye.z)), eye)
		camera.make_current()


## A direction of the floor plan in the world.
func _direction(side: Vector2i) -> Vector3:
	return Vector3(side.x, 0, -side.y)


## Centre and size of a block that stands on cells of the floor plan.
func _block(area: Rect2i, bottom: float, top: float) -> AABB:
	var middle: Vector3 = at_height(Vector2(area.position) + Vector2(area.size) * 0.5, (bottom + top) * 0.5)
	return AABB(middle, Vector3(area.size.x, top - bottom, area.size.y))


func _bottom() -> float:
	return shape.lowest * RoomLayout.LEVEL - FOUNDATION


func build_collision() -> void:
	_body = StaticBody3D.new()
	_body.name = "Solids"
	add_child(_body)
	for slab: RoomShape.Slab in shape.slabs:
		_collide(_block(slab.area, _bottom(), slab.level * RoomLayout.LEVEL))
	for area: Rect2i in shape.walls:
		_collide(_block(area, _bottom(), WALL_HEIGHT + 3.0))
	for niche: RoomShape.Niche in shape.niches:
		# Niches are only to look at.
		_collide(_block(niche.area, _bottom(), WALL_HEIGHT + 3.0))
	for cell: Vector2i in shape.ruins:
		_collide(_block(Rect2i(cell, Vector2i.ONE), _bottom(), WALL_HEIGHT + 3.0))
	for area: Rect2i in _layout.blocks:
		var ground: float = _layout.level(area.position) * RoomLayout.LEVEL
		_collide(_block(area, ground, ground + 4.0))
	for edge: RoomShape.Edge in shape.edges:
		if not _is_dressed(edge):
			continue
		var inward: Vector3 = _direction(edge.outward).abs()
		for share: float in _column_spots(edge):
			var size: Vector3 = inward * COLUMN_DEPTH + (Vector3(1, 0, 1) - inward) + Vector3.UP * 4.0
			_collide(AABB(_along(edge, share, COLUMN_DEPTH * 0.5) + Vector3.UP * 2.0, size))
	for slope: RoomShape.Slope in shape.slopes:
		var wedge: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
		var ground: float = slope.level * RoomLayout.LEVEL
		var box: AABB = _block(slope.area, ground, ground)
		var half: Vector3 = box.size * 0.5
		var up: Vector3 = _direction(slope.up)
		var points: PackedVector3Array = []
		for x: float in [-half.x, half.x]:
			for z: float in [-half.z, half.z]:
				points.append(box.position + Vector3(x, 0, z))
				points.append(box.position + Vector3(x, -0.3, z))
				if Vector3(x, 0, z).dot(up) > 0.0:
					points.append(box.position + Vector3(x, RoomLayout.LEVEL, z))
		wedge.points = points
		_add_shape(wedge, Vector3.ZERO)


func _collide(box: AABB) -> void:
	var solid_box: BoxShape3D = BoxShape3D.new()
	solid_box.size = box.size
	_add_shape(solid_box, box.position)


func _add_shape(form: Shape3D, at: Vector3) -> void:
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = form
	collision.position = at
	_body.add_child(collision)


func _build_air() -> void:
	var ground: float = shape.lowest * RoomLayout.LEVEL
	var size: Vector3 = Vector3(_layout.size.x, 7.0, _layout.size.y)
	var middle: Vector3 = at_height(Vector2(_layout.size) * 0.5, ground + 3.0)
	if look.mist_density > 0.0:
		add_child(GroundMist.create(look, size, middle, mist_speed, global_position.y + ground))
	for feature: ZoneFeature in look.features:
		feature.build_air(self, size - Vector3(1, 1, 1), middle)
	if look.shaft_energy <= 0.0:
		return
	# A pale light falls onto the far end, so there is always something to walk towards.
	var beam: SpotLight3D = SpotLight3D.new()
	beam.light_color = look.shaft_color
	beam.light_energy = look.shaft_energy
	beam.light_volumetric_fog_energy = 5.0
	beam.spot_range = 24.0
	beam.spot_angle = 15.0
	beam.shadow_enabled = true
	var target: Vector3 = to_world(Vector2(_layout.exits[0].cell + _layout.exits[1].cell) * 0.5 + _HALF)
	var from: Vector3 = target + Vector3(2.0, 13.0, 3.0)
	beam.transform = Transform3D(Basis.looking_at(target - from), from)
	add_child(beam)


func _build_floor() -> void:
	var stone: PaintedMeshBuilder = PaintedMeshBuilder.new(
		painter.masonry(look.floor_tones, Vector2i(14, 20), Vector2i(14, 30), 26, 0))
	for slab: RoomShape.Slab in shape.slabs:
		var box: AABB = _block(slab.area, _bottom(), slab.level * RoomLayout.LEVEL)
		stone.box(box.size, box.position)
	for slope: RoomShape.Slope in shape.slopes:
		_build_stairs(stone, slope)
	# Loose slabs lie along the walls.
	for edge: RoomShape.Edge in shape.edges:
		for i: int in roundi(edge.length() * 0.5 * look.wear):
			var size: Vector3 = Vector3(rng.randi_range(6, 14) * TEXEL, 2.0 * TEXEL, rng.randi_range(6, 14) * TEXEL)
			var at: Vector3 = _along(edge, rng.randf(), 0.6) + Vector3.UP * TEXEL
			stone.box(size, at.snappedf(TEXEL), rng.randf_range(0.8, 1.1))
	add_child(stone.build(1.0 - 0.62 * look.wetness))
	if look.wear <= 0.0:
		return
	var earth: PaintedMeshBuilder = PaintedMeshBuilder.new(painter.dirt())
	var layer: int = 0
	for i: int in roundi(_layout.size.x * _layout.size.y * 0.03 * look.wear):
		var cell: Vector2i = Vector2i(rng.randi_range(1, _layout.size.x - 2), rng.randi_range(1, _layout.size.y - 2))
		if not _is_flat_around(cell):
			continue
		for piece: int in 5:
			layer += 1
			# Overlapping flat blocks make a ragged, stepped patch.
			var size: Vector3 = Vector3(rng.randi_range(8, 24) * TEXEL, 0.02 + layer * 0.0002, rng.randi_range(8, 24) * TEXEL)
			earth.box(size, to_world(Vector2(cell) + _HALF) + Vector3(rng.randi_range(-10, 10), 0, rng.randi_range(-10, 10)) * TEXEL)
	if layer > 0:
		add_child(earth.build())


## Stone steps that look like stairs. One walks on a smooth slope hidden in them.
func _build_stairs(stone: PaintedMeshBuilder, slope: RoomShape.Slope) -> void:
	var ground: float = slope.level * RoomLayout.LEVEL
	var box: AABB = _block(slope.area, ground, ground)
	var up: Vector3 = _direction(slope.up)
	var across: Vector3 = (Vector3.ONE - up.abs()) * Vector3(1, 0, 1)
	for step: int in STEPS:
		var depth: float = 1.0 - float(step) / STEPS
		var height: float = (step + 0.5) * RoomLayout.LEVEL / STEPS
		stone.box(across * box.size + up.abs() * depth + Vector3.UP * height,
			box.position + up * (1.0 - depth) * 0.5 + Vector3.UP * height * 0.5, 0.92 + 0.04 * (step % 2))


func _build_walls() -> void:
	for area: Rect2i in shape.walls:
		var box: AABB = _block(area, _bottom(), WALL_HEIGHT)
		# Pillars are carved, walls are laid from stones.
		if area.size.x <= 2 and area.size.y <= 2 and _stands_free(area):
			_build_pillar(area)
		else:
			wall.box(box.size, box.position)
	var columns: int = 0
	for edge: RoomShape.Edge in shape.edges:
		if not _is_dressed(edge):
			continue
		var ground: float = edge.level * RoomLayout.LEVEL
		for part: RoomShape.Edge in shape.free_parts(edge):
			_strip(wall, part, ground + 0.25, 0.5, 0.25, 0.85)
		_strip(band, edge, ground + 4.5, 1.0, 0.1875, 0.9, true)
		_scatter_stones(edge, ground)
		for share: float in _column_spots(edge):
			_build_column(edge, share, columns)
			columns += 1


## Ruins and short corners stay bare.
func _is_dressed(edge: RoomShape.Edge) -> bool:
	return not edge.is_ruin and edge.length() >= 3


## Where the columns of a wall stand, from one end to the other. Doors, niches and plants stay free.
func _column_spots(edge: RoomShape.Edge) -> PackedFloat32Array:
	var spots: PackedFloat32Array = []
	var amount: int = floori(edge.length() / column_step)
	for i: int in amount:
		var share: float = (i + 0.5) / amount
		var foot: Vector3 = _along(edge, share, 0.5)
		if not _is_taken(edge, share) and not _plants.any(func(plant: Vector2i) -> bool:
				return to_world(RoomLayout.middle(plant)).distance_to(foot) < 1.5):
			spots.append(share)
	return spots


func _build_column(edge: RoomShape.Edge, share: float, index: int) -> void:
	var inward: Vector3 = -_direction(edge.outward)
	var across: Vector3 = (Vector3.ONE - inward.abs()) * Vector3(1, 0, 1)
	var foot: Vector3 = _along(edge, share, 0.0)
	shaft.box(inward.abs() * COLUMN_DEPTH + across + Vector3.UP * 4.0, foot + inward * COLUMN_DEPTH * 0.5 + Vector3.UP * 2.0, 0.95, true)
	band.box(inward.abs() * 0.5 + across * 1.25 + Vector3.UP * 0.5, foot + inward * 0.25 + Vector3.UP * 0.25, 0.9, true)
	if look.torch_spacing > 0 and index % look.torch_spacing == 0 and torch_count() < max_torches:
		torch(foot + inward * 0.6 + Vector3.UP * 2.35, inward, torch_count() < shadow_torches)
	elif look.torch_spacing == 0 and candle_spacing > 0 and index % candle_spacing == 0:
		_build_candles(foot + inward * 0.75, across)
	for side: int in [-1, 1]:
		# 3 metres wide, so it must not start near an opening.
		var at: float = share + side * rng.randf_range(1.2, 2.2) / edge.length()
		if rng.randf() < look.hanging_rate * 0.6 and at > 0.0 and at < 1.0 and not _is_taken(edge, at, 1.5):
			hanging.face(_along(edge, at, 0.2) + Vector3.UP * rng.randf_range(2.6, 5.6), inward, Vector3.DOWN, Vector2(3, 4))


## A few candles on the floor. They light the wall and show the outline of whoever stands before it.
func _build_candles(at: Vector3, across: Vector3) -> void:
	for i: int in 5:
		candle(at + across * (i - 2) * 0.2, rng.randi_range(2, 7) * TEXEL)
	lamp(at + Vector3.UP * 1.1, look.torch_color, candle_light, 9.0)


func _build_pillar(area: Rect2i) -> void:
	var foot: Vector3 = to_world(Vector2(area.position) + Vector2(area.size) * 0.5)
	foot.y = _ground_beside(area)
	var size: Vector3 = Vector3(area.size.x, 0, area.size.y)
	shaft.box(size * 0.8 + Vector3.UP * WALL_HEIGHT, foot + Vector3.UP * WALL_HEIGHT * 0.5, 1.0, true)
	for piece: Array in [[1.0, 0.1875, 0.375, 0.85], [0.9, 0.5, 0.25, 1.0], [1.0, 5.35, 0.625, 1.0]]:
		band.box(size * (piece[0] as float) + Vector3.UP * (piece[2] as float), foot + Vector3.UP * (piece[1] as float), piece[3], true)


## What is left of the fallen wall. Always higher than a man, so it hides what is behind it.
func _build_ruins() -> void:
	for cell: Vector2i in shape.ruins:
		var height: float = snappedf(rng.randf_range(2.6, 5.5), 0.25)
		var box: AABB = _block(Rect2i(cell, Vector2i.ONE), 0.0, height)
		wall.box(box.size, box.position, rng.randf_range(0.8, 1.05))


func _build_ledges() -> void:
	for ledge: RoomShape.Edge in shape.ledges:
		# A pale carved lip, so nobody steps over the edge by accident.
		var ground: float = ledge.level * RoomLayout.LEVEL
		_strip(band, ledge, ground + 0.03, 0.1875, 0.3, 1.15, true)


func _build_niches() -> void:
	var fitting: Array[ZoneFeature] = look.features.filter(func(feature: ZoneFeature) -> bool: return feature.has_piece())
	for index: int in shape.niches.size():
		var niche: RoomShape.Niche = shape.niches[index]
		var inward: Vector3 = -_direction(niche.outward)
		var turn: Basis = Basis(Vector3.UP, atan2(-inward.z, inward.x))
		var middle: Vector3 = at_height(Vector2(niche.area.position) + Vector2(niche.area.size) * 0.5, niche.level * RoomLayout.LEVEL)
		var place: ZoneBuilder = ZoneBuilder.new()
		place.name = "Niche%d" % index
		place.prepare_like(self, rng.randi())
		# In the niche the back wall is at the same place as the left wall of the sample hall.
		place.transform = Transform3D(turn, middle - turn * Vector3(-ZoneHall.HALF_WIDTH + RoomShape.NICHE.y * 0.5, 0, 0))
		add_child(place)
		if fitting.is_empty():
			_build_grave(place)
		else:
			@warning_ignore("integer_division")
			fitting[index % fitting.size()].build_piece(place, index / fitting.size())
		place.finish()


## For zones without things of their own: a tomb or only candles.
func _build_grave(place: ZoneBuilder) -> void:
	var top: float = 0.0
	if look.tombs:
		place.wall.box(Vector3(1.0, 0.75, 2.25), Vector3(-6.2, 0.375, 0), 0.9)
		place.band.box(Vector3(1.1875, 0.25, 2.4375), Vector3(-6.2, 0.875, 0), 1.0, true)
		top = 1.0
	for i: int in 9:
		var z: float = place.rng.randf_range(-1.1, 1.1)
		place.candle(Vector3(-6.2 + place.rng.randf_range(-0.4, 0.4), top, z), place.rng.randi_range(2, 6) * TEXEL)
	place.lamp(Vector3(-5.6, top + 0.8, 0), look.torch_color, look.candle_energy * 1.5, 7.0)
	place.embers(Vector3(-6.2, top + 0.35, 0), Vector3(0.7, 0.1, 2.0), 12, 0.4, 0.025)


## A tall carved stone with a fire on it. It can be seen from the entrance.
func _build_landmark() -> void:
	if _layout.blocks.is_empty():
		return
	var area: Rect2i = _layout.blocks[0]
	var foot: Vector3 = to_world(Vector2(area.position) + Vector2(area.size) * 0.5)
	band.box(Vector3(2.0, 0.5, 2.0), foot + Vector3.UP * 0.25, 0.85, true)
	band.box(Vector3(1.5, 0.5, 1.5), foot + Vector3.UP * 0.75, 0.95, true)
	shaft.box(Vector3(1.0, 2.5, 1.0), foot + Vector3.UP * 2.25, 1.0, true)
	band.box(Vector3(1.5, 0.375, 1.5), foot + Vector3.UP * 3.6875, 1.05, true)
	var top: Vector3 = foot + Vector3.UP * 3.875
	glow_box(Vector3(0.8, 0.1, 0.8), top + Vector3.UP * 0.05, look.torch_color, 1.5)
	for i: int in 3:
		flame(top + Vector3((i - 1) * 0.25, 0.05, 0), Vector2(0.7, rng.randf_range(0.8, 1.2)))
	flicker(lamp(top + Vector3.UP * 1.2, look.torch_color, torch_energy, 13.0, true))
	embers(top + Vector3.UP * 0.5, Vector3(0.6, 0.3, 0.6), 60, 1.2)


## Broken blocks of the zone's own stone, high enough to hide behind.
func _build_cover() -> void:
	for i: int in range(1, _layout.blocks.size()):
		var area: Rect2i = _layout.blocks[i]
		var foot: Vector3 = to_world(Vector2(area.position) + Vector2(area.size) * 0.5)
		var size: Vector3 = Vector3(area.size.x, 0, area.size.y)
		band.box(size + Vector3.UP * 0.375, foot + Vector3.UP * 0.1875, 0.85, true)
		for y: int in area.size.y * 2:
			for x: int in area.size.x * 2:
				var height: float = snappedf(rng.randf_range(1.25, 2.5), 0.125)
				var corner: Vector3 = foot - size * 0.5 + Vector3(x + 0.5, 0, y + 0.5) * 0.5
				corner = corner.lerp(foot, 0.08)
				wall.box(Vector3(0.5, height, 0.5), corner + Vector3.UP * (height * 0.5 + 0.25), rng.randf_range(0.85, 1.1))


## Dark openings with a carved frame. The exits have their own light. The doors themselves come later.
func _build_doors() -> void:
	_build_frame(_layout.entrance)
	for exit: RoomLayout.Doorway in _layout.exits:
		var place: Transform3D = _build_frame(exit)
		var light: OmniLight3D = lamp(place * Vector3(0, 3.6, 0.9), exit_color, exit_energy, 9.0)
		# Seen from afar, these mark the way on.
		for side: int in [-1, 1]:
			flame(place * Vector3(side * 1.25, 3.6, 0.3), Vector2(0.4, 0.6))
		_exit_lights.append(light)


func _build_frame(door: RoomLayout.Doorway) -> Transform3D:
	var place: Transform3D = door_transform(door)
	glow_box(Vector3(2.0, 3.0, 0.06), place * Vector3(0, 1.5, 0.03), Color("050505"), 0.0, place.basis)
	for side: int in [-1, 1]:
		shaft.turned_box(Vector3(0.5, 3.0, 0.375), place.translated_local(Vector3(side * 1.25, 1.5, 0.1875)), 1.0, true)
	band.turned_box(Vector3(3.25, 0.625, 0.5), place.translated_local(Vector3(0, 3.3125, 0.25)), 1.05, true)
	return place


## A bar along a wall or ledge, its middle at this height. It sticks out into the room, or over the ledge.
func _strip(blocks: PaintedMeshBuilder, edge: RoomShape.Edge, height: float, tall: float, deep: float, light: float, fitted: bool = false) -> void:
	var inward: Vector3 = -_direction(edge.outward)
	var across: Vector3 = (Vector3.ONE - inward.abs()) * Vector3(1, 0, 1)
	var middle: Vector3 = _along(edge, 0.5, deep * 0.5)
	middle.y = height
	blocks.box(across * edge.length() + inward.abs() * deep + Vector3.UP * tall, middle, light, fitted)


## A point at the foot of a wall. share runs from one end to the other, away is the distance from the wall.
func _along(edge: RoomShape.Edge, share: float, away: float) -> Vector3:
	var along: Vector2 = Vector2(absi(edge.outward.y), absi(edge.outward.x))
	var point: Vector2 = Vector2(edge.area.position) + _HALF - along * 0.5 + along * share * edge.length()
	return at_height(point + Vector2(edge.outward) * (0.5 - away), edge.level * RoomLayout.LEVEL)


## Whether a door or a niche is at this point of the wall, or nearer than the margin.
func _is_taken(edge: RoomShape.Edge, share: float, margin: float = 0.7) -> bool:
	var point: Vector3 = _along(edge, share, 0.0)
	for door: RoomLayout.Doorway in _layout.doorways():
		if door_transform(door).origin.distance_to(point) < 1.8 + margin:
			return true
	for niche: RoomShape.Niche in shape.niches:
		if niche.outward == edge.outward and _in_front_of(niche, point, margin):
			return true
	return false


func _in_front_of(niche: RoomShape.Niche, point: Vector3, margin: float) -> bool:
	var box: AABB = _block(niche.area, -50.0, 50.0)
	return AABB(box.position - box.size * 0.5, box.size).grow(margin).has_point(point)


func _scatter_stones(edge: RoomShape.Edge, ground: float) -> void:
	var inward: Vector3 = -_direction(edge.outward)
	var across: Vector3 = (Vector3.ONE - inward.abs()) * Vector3(1, 0, 1)
	for i: int in floori(edge.length() * look.wear * 0.8):
		# One stone in each stretch, so they never overlap.
		var share: float = (i + rng.randf_range(0.35, 0.65)) / floori(edge.length() * look.wear * 0.8)
		if _is_taken(edge, share):
			continue
		var at: Vector3 = _along(edge, share, TEXEL).snappedf(TEXEL)
		at.y = ground + snappedf(rng.randf_range(0.9, 3.8), TEXEL)
		wall.box(across * rng.randi_range(6, 12) * TEXEL + inward.abs() * 2.0 * TEXEL + Vector3.UP * rng.randi_range(5, 10) * TEXEL, at, rng.randf_range(0.75, 1.15))


## Whether floor surrounds this piece of wall.
func _stands_free(area: Rect2i) -> bool:
	return Rect2i(Vector2i.ZERO, _layout.size).encloses(area.grow(1)) \
		and _layout.has_floor(area.position - Vector2i.ONE) and _layout.has_floor(area.end)


func _ground_beside(area: Rect2i) -> float:
	return _layout.level(area.position - Vector2i.ONE) * RoomLayout.LEVEL


func _is_flat_around(cell: Vector2i) -> bool:
	for y: int in range(-1, 2):
		for x: int in range(-1, 2):
			var near: Vector2i = cell + Vector2i(x, y)
			if not _layout.has_floor(near) or _layout.level(near) != _layout.level(cell):
				return false
	return true

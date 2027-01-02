class_name ZoneHall
extends ZoneBuilder
## Sample hall that shows the look of a zone: walls, pillars, light and collision.

const HALF_WIDTH: float = 7.0
const NEAR: float = 20.0
const FAR: float = -20.0
const PILLAR_X: float = 4.3
const PILLAR_STEP: float = 5.4
const BAYS: int = 6
## The rib with this index has lost its middle part.
const BROKEN_RIB: int = 2
const BROKEN_HALF_WIDTH: float = 1.6

@export var chandelier_energy: float = 3.0

var _candle_spots: PackedVector3Array = []


func _ready() -> void:
	if not prepare(7):
		return
	build_environment()
	_build_falling_light()
	_build_mist()
	_build_floor()
	_build_walls()
	_build_pillars()
	if look.tombs:
		_build_tombs()
	_build_candles()
	_build_chandeliers()
	for feature: ZoneFeature in look.features:
		feature.build(self)
	finish()


## Middle of the wall section between two columns. Index runs from 0 to BAYS - 1.
static func bay_z(index: int) -> float:
	return NEAR - 6.0 - index * PILLAR_STEP


## Where the candles of the floor and tomb groups stand.
func candle_spots() -> PackedVector3Array:
	return _candle_spots


## Spreads stones over a wall without overlaps, because overlapping faces flicker.
static func scatter_stones(source: RandomNumberGenerator, attempts: int) -> Array[Rect2]:
	var stones: Array[Rect2] = []
	for i: int in attempts:
		var size: Vector2 = Vector2(source.randi_range(8, 18), source.randi_range(5, 10)) * TEXEL
		var at: Vector2 = Vector2(source.randf_range(FAR, NEAR), source.randf_range(0.9, 6.0)).snappedf(TEXEL)
		var stone: Rect2 = Rect2(at, size)
		if not stones.any(func(other: Rect2) -> bool: return other.intersects(stone, true)):
			stones.append(stone)
	return stones


func _build_falling_light() -> void:
	if look.shaft_energy <= 0.0:
		return
	var beam: SpotLight3D = SpotLight3D.new()
	beam.light_color = look.shaft_color
	beam.light_energy = look.shaft_energy
	beam.light_volumetric_fog_energy = 5.0
	beam.spot_range = 24.0
	beam.spot_angle = 15.0
	beam.shadow_enabled = true
	beam.position = Vector3(3.5, 13.0, FAR + 3.0)
	add_child(beam)
	beam.look_at(Vector3(-0.5, 0, FAR + 7.5))


## Mist over the whole floor, torn by slow noise.
func _build_mist() -> void:
	if look.mist_density > 0.0:
		add_child(GroundMist.create(look, Vector3(HALF_WIDTH * 2.0, 7.0, NEAR - FAR), Vector3(0, 3, 0), mist_speed))


func _build_floor() -> void:
	var slabs: PaintedMeshBuilder = PaintedMeshBuilder.new(painter.masonry(look.floor_tones, Vector2i(14, 20), Vector2i(14, 30), 26, 0))
	slabs.box(Vector3(HALF_WIDTH * 2.0 + 2.0, 1, NEAR - FAR + 2.0), Vector3(0, -0.5, 0))
	# Loose slabs stay beside the walking path.
	for i: int in roundi(26 * look.wear):
		var size: Vector3 = Vector3(rng.randi_range(6, 16) * TEXEL, 2.0 * TEXEL, rng.randi_range(6, 16) * TEXEL)
		slabs.box(size, Vector3((-1 if i % 2 == 0 else 1) * rng.randf_range(5.2, 6.5), TEXEL, rng.randf_range(FAR + 1, NEAR - 1)).snappedf(TEXEL), rng.randf_range(0.8, 1.1))
	add_child(slabs.build(1.0 - 0.62 * look.wetness))
	var earth: PaintedMeshBuilder = PaintedMeshBuilder.new(painter.dirt())
	for i: int in roundi(16 * look.wear):
		var at: Vector3 = Vector3(rng.randf_range(-6.0, 6.0), 0.0, rng.randf_range(FAR + 2, NEAR - 2)).snappedf(TEXEL)
		# Overlapping flat blocks make a ragged, stepped patch.
		for piece: int in 5:
			var size: Vector3 = Vector3(rng.randi_range(8, 28) * TEXEL, 0.02 + (i * 5 + piece) * 0.0006, rng.randi_range(8, 28) * TEXEL)
			earth.box(size, at + Vector3(rng.randi_range(-10, 10), 0, rng.randi_range(-10, 10)) * TEXEL)
	if look.wear > 0.0:
		add_child(earth.build())
	solid(Vector3(HALF_WIDTH * 2.0 + 4.0, 1, NEAR - FAR + 4.0), Vector3(0, -0.5, 0))


func _build_walls() -> void:
	var length: float = NEAR - FAR + 2.0
	for side: int in [-1, 1]:
		var inner: float = side * HALF_WIDTH
		wall.box(Vector3(1, 9, length), Vector3(inner + side * 0.5, 4.5, 0))
		wall.box(Vector3(0.25, 0.5, length), Vector3(inner - side * 0.125, 0.25, 0), 0.85)
		band.box(Vector3(0.1875, 1, length), Vector3(inner - side * 0.09, 4.5, 0), 0.9, true)
		# A few stones stick out of the old wall.
		for stone: Rect2 in scatter_stones(rng, roundi(40 * look.wear)):
			var middle: Vector2 = stone.get_center()
			wall.box(Vector3(2.0 * TEXEL, stone.size.y, stone.size.x), Vector3(inner - side * TEXEL, middle.y, middle.x), rng.randf_range(0.75, 1.15))
		var z: float = NEAR - 3.3
		while z > FAR + 1.0:
			shaft.box(Vector3(0.375, 4, 1), Vector3(inner - side * 0.1875, 2, z), 0.95, true)
			band.box(Vector3(0.5, 0.5, 1.25), Vector3(inner - side * 0.25, 0.25, z), 0.9, true)
			solid(Vector3(0.375, 4, 1), Vector3(inner - side * 0.1875, 2, z))
			for card: int in 2:
				if rng.randf() < look.hanging_rate:
					hanging.face(Vector3(inner - side * 0.2, rng.randf_range(2.6, 5.6), z + rng.randf_range(-3.6, -1.2)), Vector3.LEFT * side, Vector3.DOWN, Vector2(3, 4))
			z -= PILLAR_STEP
		solid(Vector3(1, 12, length + 2.0), Vector3(inner + side * 0.5, 5, 0))
	for end: float in [1.0, -1.0]:
		var z: float = end * NEAR
		wall.box(Vector3(HALF_WIDTH * 2.0 + 2.0, 9, 1), Vector3(0, 4.5, z + end * 0.5))
		band.box(Vector3(HALF_WIDTH * 2.0, 1, 0.1875), Vector3(0, 4.5, z - end * 0.09), 0.9, true)
		for x: float in [-3.5, -1.5, 1.5, 3.5]:
			shaft.box(Vector3(1, 4, 0.375), Vector3(x, 2, z - end * 0.1875), 0.95, true)
			solid(Vector3(1, 4, 0.375), Vector3(x, 2, z - end * 0.1875))
		solid(Vector3(HALF_WIDTH * 2.0 + 4.0, 12, 1), Vector3(0, 5, z + end * 0.5))


func _build_pillars() -> void:
	var z: float = NEAR - 6.0
	var index: int = 0
	while z > FAR + 5.0:
		for side: int in [-1, 1]:
			var x: float = side * PILLAR_X
			shaft.box(Vector3(1, 4.5, 1), Vector3(x, 2.8, z), 1.0, true)
			band.box(Vector3(1.5, 0.3125, 1.5), Vector3(x, 0.156, z), 0.85, true)
			band.box(Vector3(1.25, 0.25, 1.25), Vector3(x, 0.43, z), 1.0, true)
			band.box(Vector3(1.625, 0.625, 1.625), Vector3(x, 5.35, z), 1.0, true)
			if rng.randf() < look.hanging_rate * 0.8:
				hanging.face(Vector3(x, 3.4, z + 0.54), Vector3.BACK, Vector3.DOWN, Vector2(1.5, 3.4), 1.0, true)
			solid(Vector3(1.25, 6, 1.25), Vector3(x, 3, z))
		if look.torch_spacing > 0 and index % look.torch_spacing == 0:
			var side: int = -1 if (index / look.torch_spacing) % 2 == 0 else 1
			torch(Vector3(side * (PILLAR_X - 0.72), 2.35, z), Vector3.LEFT * side)
		_rib(z, index == BROKEN_RIB)
		z -= PILLAR_STEP
		index += 1


## A vault rib stacked from blocks. A broken one has a hole in the middle.
func _rib(z: float, broken: bool) -> void:
	for step: int in 18:
		var x: float = -4.25 + step * 0.5
		if broken and absf(x) < BROKEN_HALF_WIDTH:
			continue
		var low: float = vault_height(absf(x) + 0.25)
		var high: float = vault_height(maxf(absf(x) - 0.25, 0.0)) + 0.5
		wall.box(Vector3(0.5, high - low, 0.75), Vector3(x, (low + high) * 0.5, z), rng.randf_range(0.7, 0.95))


## Height of the vault ribs at a distance from the middle of the hall.
static func vault_height(x: float) -> float:
	return snappedf(5.5 + sqrt(maxf(1.0 - pow(x / 4.5, 2.0), 0.0)) * 2.2, 0.125)


func _build_tombs() -> void:
	for i: int in 4:
		var at: Vector3 = Vector3((-1 if i % 2 == 0 else 1) * 5.9, 0, _tomb_z(i))
		wall.box(Vector3(1.0, 0.75, 2.25), at + Vector3.UP * 0.375, 0.9)
		band.box(Vector3(1.1875, 0.25, 2.4375), at + Vector3.UP * 0.875, 1.0, true)
		solid(Vector3(1.2, 2.0, 2.45), at)


func _tomb_z(index: int) -> float:
	return 11.3 - index * PILLAR_STEP


func _build_candles() -> void:
	for group: int in look.candle_groups:
		# Groups stand on the two sides in turn, clear of the walking path.
		var z: float = lerpf(NEAR - 2.0, FAR + 2.0, (group + 0.5) / look.candle_groups)
		var center: Vector3 = Vector3((-1 if group % 2 == 0 else 1) * 5.9, 0, z)
		var nearest: float = INF
		for tomb: int in (4 if look.tombs else 0):
			if (tomb % 2 == 0) == (center.x < 0.0) and absf(z - _tomb_z(tomb)) < absf(z - nearest):
				nearest = _tomb_z(tomb)
		if absf(z - nearest) < 1.3:
			center.y = 1.0
		for i: int in 7:
			var at: Vector3 = center + Vector3(rng.randf_range(-0.38, 0.38), 0, rng.randf_range(-0.45, 0.45))
			# A candle stands fully on the lid or fully beside the tomb, never over the edge.
			if center.y > 0.0:
				at.z = clampf(at.z, nearest - 1.1, nearest + 1.1)
			elif absf(at.z - nearest) < 1.3:
				at.z = nearest + signf(z - nearest) * 1.3
			_candle_spots.append(at)
			candle(at, rng.randi_range(2, 6) * TEXEL)
		lamp(center + Vector3.UP * 0.8, look.torch_color, look.candle_energy, 6.0)
		embers(center + Vector3.UP * 0.35, Vector3(0.7, 0.1, 0.8), 12, 0.4, 0.025)


func _build_chandeliers() -> void:
	for i: int in look.chandeliers:
		# Halfway between two ribs, high enough to walk under.
		var center: Vector3 = Vector3(0, 4.0, NEAR - 6.0 - PILLAR_STEP * (i * 2 + 0.5))
		band.box(Vector3(2.0, 0.1875, 0.25), center, 0.9, true)
		band.box(Vector3(0.25, 0.1875, 2.0), center, 0.9, true)
		glow_box(Vector3(0.06, 5.0, 0.06), center + Vector3.UP * 2.5, Color("17140f"), 0.0)
		for arm: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
			for reach: float in [0.45, 0.9]:
				candle(center + arm * reach + Vector3.UP * 0.09, rng.randi_range(2, 4) * TEXEL)
		# Below the wheel, so the wheel itself does not darken the floor.
		lamp(center + Vector3.DOWN * 0.3, look.torch_color, chandelier_energy, 11.0, true)

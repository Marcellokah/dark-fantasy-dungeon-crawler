class_name HubHall
extends ZoneBuilder
## The hall of the cathedral: a straight way from the gate to the shaft, with the stations beside it.
## It is built like the zones, from the same stone and light, only the floor plan is its own.
## The markers under Places decide where the stations stand.

const SIDE: float = 7.5
const GATE: float = 2.0
const END: float = -34.0
const HEIGHT: float = 14.0
## The opening of the shaft, seen from above: x and z.
const PIT: Rect2 = Rect2(-5.0, -30.0, 10.0, 10.0)
const PIT_DEPTH: float = 24.0
const RIM: float = 0.5
const RIM_HEIGHT: float = 1.0
const LIFT_HALF_WIDTH: float = 1.5
const PILLARS: Array[float] = [-6.6, -12.2, -17.8]
const VAULT_LIFT: float = 4.0
## Where the hooks are along both walls, so that no pillar hides them from the gate.
const HOOKS: Array[float] = [-0.9, -2.4, -8.2, -14.8, -16.4]
const HOOK_HEIGHT: float = 3.25
const LEDGE_HEIGHT: float = 2.0
const CANDLES_PER_TROPHY: int = 5
## Each iron stand carries three candles.
const STANDS: Array[Vector3] = [Vector3(-2.6, 0, -4.0), Vector3(2.6, 0, -4.0), Vector3(-2.75, 0, -18.5), Vector3(2.75, 0, -18.5)]

## The hooks that already hold the keepsake of a boss, 0 to 9.
@export var trophies: Array[int] = []
## How far the draught from the shaft bends the candle flames.
@export_range(0.0, 60.0, 1.0, "suffix:°") var flame_lean: float = 28.0
@export var stand_energy: float = 2.6
@export var trophy_energy: float = 1.0

var _flames: Array[MeshInstance3D] = []
var _lit: Array[int] = []
var _wood: PaintedMeshBuilder
var _straw: PaintedMeshBuilder
var _iron: PaintedMeshBuilder


static func hook_count() -> int:
	return HOOKS.size() * 2


## Where a keepsake hangs. Even numbers are on the left wall.
static func hook_position(index: int) -> Vector3:
	var side: float = -1.0 if index % 2 == 0 else 1.0
	return Vector3(side * (SIDE - 0.25), HOOK_HEIGHT, HOOKS[index / 2])


func burning_candles() -> int:
	return _flames.size()


func flames() -> Array[MeshInstance3D]:
	return _flames


## Lights the candles of a hook. Once lit, they stay lit.
func light_trophy(index: int) -> void:
	if index < 0 or index >= hook_count() or _lit.has(index):
		return
	_lit.append(index)
	var hook: Vector3 = hook_position(index)
	for i: int in CANDLES_PER_TROPHY:
		_leaning_candle(Vector3(hook.x, LEDGE_HEIGHT, hook.z + (i - 2) * 0.19), (3 + (i * 2 + index) % 4) * TEXEL)
	flicker(lamp(Vector3(hook.x - signf(hook.x) * 0.4, LEDGE_HEIGHT + 0.6, hook.z), look.torch_color, trophy_energy, 5.0))


func _ready() -> void:
	if not look is HubLook or not prepare(7):
		push_error("The hub needs a HubLook without mistakes")
		return
	build_environment()
	_build_depth()
	_build_mist()
	_build_floor()
	_build_walls()
	_build_pillars()
	_build_candles()
	finish()


## Cold light and breath that come up the shaft.
func _build_depth() -> void:
	var colors: HubLook = look as HubLook
	var middle: Vector2 = PIT.get_center()
	# The cold light from below reaches the rim and the chains, never the way to it.
	var glow: OmniLight3D = lamp(Vector3(middle.x, -3.0, middle.y), colors.depth_color, colors.depth_energy, 13.0)
	glow.light_volumetric_fog_energy = 0.15
	var breath: ParticleCloud = ParticleCloud.puffs(colors.depth_color, 0.1, 2.6, 26, 7.0, Vector3(PIT.size.x - 2.0, 1.0, PIT.size.y - 2.0))
	breath.position = Vector3(middle.x, -3.5, middle.y)
	add_child(breath.fly(Vector3.UP, 0.8, 12.0, Vector3.ZERO, 0.4))


func _build_mist() -> void:
	var length: float = GATE - END
	# Starts at the floor, otherwise it would fill the shaft like water.
	add_child(GroundMist.create(look, Vector3(SIDE * 2.0, 7.0, length), Vector3(0, 3.5, GATE - length * 0.5), mist_speed))


func _build_floor() -> void:
	var slabs: PaintedMeshBuilder = PaintedMeshBuilder.new(painter.masonry(look.floor_tones, Vector2i(14, 20), Vector2i(14, 30), 26, 0))
	var wide: float = SIDE + 1.0
	# Four pieces around the shaft.
	_slab(slabs, Rect2(-wide, PIT.end.y, wide * 2.0, GATE + 1.0 - PIT.end.y))
	_slab(slabs, Rect2(-wide, END - 1.0, wide * 2.0, PIT.position.y - END + 1.0))
	_slab(slabs, Rect2(-wide, PIT.position.y, wide + PIT.position.x, PIT.size.y))
	_slab(slabs, Rect2(PIT.end.x, PIT.position.y, wide - PIT.end.x, PIT.size.y))
	add_child(slabs.build(1.0 - 0.62 * look.wetness))
	var earth: PaintedMeshBuilder = PaintedMeshBuilder.new(painter.dirt())
	for i: int in 12:
		# Dirt gathers along the walls, the middle is worn clean by feet.
		var at: Vector3 = Vector3((-1 if i % 2 == 0 else 1) * rng.randf_range(4.0, 6.2), 0, rng.randf_range(-18.0, 0.0)).snappedf(TEXEL)
		for piece: int in 4:
			var size: Vector3 = Vector3(rng.randi_range(8, 24) * TEXEL, 0.02 + (i * 4 + piece) * 0.0006, rng.randi_range(8, 24) * TEXEL)
			earth.box(size, at + Vector3(rng.randi_range(-8, 8), 0, rng.randi_range(-8, 8)) * TEXEL)
	add_child(earth.build())


func _slab(slabs: PaintedMeshBuilder, area: Rect2) -> void:
	var middle: Vector2 = area.get_center()
	var size: Vector3 = Vector3(area.size.x, 1.0, area.size.y)
	slabs.box(size, Vector3(middle.x, -0.5, middle.y))
	solid(size, Vector3(middle.x, -0.5, middle.y))


func _build_walls() -> void:
	var colors: HubLook = look as HubLook
	_wood = PaintedMeshBuilder.new(painter.masonry(colors.wood, Vector2i(5, 7), Vector2i(30, 60), 30, 10))
	_straw = PaintedMeshBuilder.new(painter.blotches(colors.straw), PaintedMeshBuilder.CHARACTER_DENSITY)
	_iron = PaintedMeshBuilder.new(painter.blotches(colors.iron))
	var length: float = GATE - END
	var middle: float = (GATE + END) * 0.5
	for side: int in [-1, 1]:
		_solid_wall(Vector3(1, HEIGHT, length + 2.0), Vector3(side * (SIDE + 0.5), HEIGHT * 0.5, middle))
		wall.box(Vector3(0.25, 0.5, length), Vector3(side * (SIDE - 0.125), 0.25, middle), 0.85)
		band.box(Vector3(0.1875, 1, length), Vector3(side * (SIDE - 0.09), 5.5, middle), 0.9, true)
		for z: float in PILLARS:
			shaft.box(Vector3(0.375, 9, 1), Vector3(side * (SIDE - 0.1875), 4.5, z), 0.9, true)
			solid(Vector3(0.375, 9, 1), Vector3(side * (SIDE - 0.1875), 4.5, z))
		for i: int in 26:
			var size: Vector2 = Vector2(rng.randi_range(8, 18), rng.randi_range(5, 10)) * TEXEL
			wall.box(Vector3(2.0 * TEXEL, size.y, size.x), Vector3(side * (SIDE - TEXEL), snappedf(rng.randf_range(6.5, 12.0), TEXEL), snappedf(lerpf(END + 1.0, GATE - 1.0, (i + 0.5) / 26.0), TEXEL)), rng.randf_range(0.75, 1.15))
	for end: float in [GATE, END]:
		var outward: float = 1.0 if end == GATE else -1.0
		_solid_wall(Vector3(SIDE * 2.0 + 2.0, HEIGHT, 1), Vector3(0, HEIGHT * 0.5, end + outward * 0.5))
		band.box(Vector3(SIDE * 2.0, 1, 0.1875), Vector3(0, 7.5, end - outward * 0.09), 0.9, true)
	_build_gate()
	_build_pit()
	_build_hooks()
	_build_stations()
	# After everything that is made of them.
	add_child(_wood.build())
	add_child(_straw.build())
	add_child(_iron.build(0.7))


func _solid_wall(size: Vector3, at: Vector3) -> void:
	wall.box(size, at)
	solid(size, at)


## Two closed wings behind the hero. There is no way back through them.
func _build_gate() -> void:
	for side: int in [-1, 1]:
		_wood.box(Vector3(1.9375, 6, 0.125), Vector3(side * 1.0, 3, GATE - 0.0625))
		shaft.box(Vector3(1, 6.5, 0.375), Vector3(side * 2.5, 3.25, GATE - 0.1875), 1.0, true)
		solid(Vector3(1, 6.5, 0.375), Vector3(side * 2.5, 3.25, GATE - 0.1875))
		for y: float in [1.0, 3.0, 5.0]:
			_iron.box(Vector3(1.8125, 0.1875, 0.0625), Vector3(side * 1.0, y, GATE - 0.15))
	band.box(Vector3(6, 0.75, 0.5), Vector3(0, 6.5, GATE - 0.25), 1.0, true)


func _build_pit() -> void:
	var middle: Vector2 = PIT.get_center()
	var deep: float = -1.0 - PIT_DEPTH * 0.5
	for side: int in [-1, 1]:
		wall.box(Vector3(1, PIT_DEPTH, PIT.size.y + 2.0), Vector3(side * (PIT.size.x * 0.5 + 0.5), deep, middle.y), 0.7)
		wall.box(Vector3(PIT.size.x, PIT_DEPTH, 1), Vector3(0, deep, middle.y + side * (PIT.size.y * 0.5 + 0.5)), 0.7)
		_rim(Vector3(RIM, RIM_HEIGHT, PIT.size.y + RIM * 2.0), Vector3(side * (PIT.size.x + RIM) * 0.5, 0, middle.y))
		# The front is open in the middle, where the lift hangs.
		var part: float = PIT.size.x * 0.5 - LIFT_HALF_WIDTH
		_rim(Vector3(part, RIM_HEIGHT, RIM), Vector3(side * (LIFT_HALF_WIDTH + part * 0.5), 0, PIT.end.y + RIM * 0.5))
	_rim(Vector3(PIT.size.x, RIM_HEIGHT, RIM), Vector3(0, 0, PIT.position.y - RIM * 0.5))
	_build_lift_gate()


func _rim(size: Vector3, at: Vector3) -> void:
	band.box(size, at + Vector3.UP * size.y * 0.5, 1.0, true)
	solid(size, at + Vector3.UP * size.y * 0.5)


## Bars in the gap of the rim. They go when the lift comes: free the node called LiftGate.
func _build_lift_gate() -> void:
	var bars: PaintedMeshBuilder = PaintedMeshBuilder.new(painter.blotches((look as HubLook).iron))
	for i: int in 7:
		bars.box(Vector3(0.0625, RIM_HEIGHT, 0.0625), Vector3((i - 3) * 0.4375, 0, 0))
	for y: float in [-0.3125, 0.4375]:
		bars.box(Vector3(LIFT_HALF_WIDTH * 2.0, 0.125, 0.125), Vector3(0, y, 0))
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(LIFT_HALF_WIDTH * 2.0, RIM_HEIGHT, RIM)
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	var gate: StaticBody3D = StaticBody3D.new()
	gate.name = "LiftGate"
	gate.position = Vector3(0, RIM_HEIGHT * 0.5, PIT.end.y + RIM * 0.5)
	gate.add_child(collision)
	gate.add_child(bars.build(0.7))
	add_child(gate)


func _build_hooks() -> void:
	for index: int in hook_count():
		var at: Vector3 = hook_position(index)
		var side: float = signf(at.x)
		_iron.box(Vector3(0.0625, 0.75, 0.5), Vector3(side * (SIDE - 0.03), at.y + 0.125, at.z), 0.7)
		_iron.box(Vector3(0.375, 0.125, 0.125), Vector3(side * (SIDE - 0.1875), at.y, at.z), 1.5)
		_iron.box(Vector3(0.125, 0.25, 0.125), Vector3(side * (SIDE - 0.3125), at.y + 0.1875, at.z), 1.5)
		band.box(Vector3(0.5, 0.25, 1.125), Vector3(side * (SIDE - 0.25), LEDGE_HEIGHT - 0.125, at.z), 1.0, true)


func _build_pillars() -> void:
	for z: float in PILLARS:
		for side: int in [-1, 1]:
			var x: float = side * ZoneHall.PILLAR_X
			shaft.box(Vector3(1, 8.5, 1), Vector3(x, 4.8, z), 1.0, true)
			band.box(Vector3(1.5, 0.3125, 1.5), Vector3(x, 0.156, z), 0.85, true)
			band.box(Vector3(1.25, 0.25, 1.25), Vector3(x, 0.43, z), 1.0, true)
			band.box(Vector3(1.625, 0.625, 1.625), Vector3(x, 9.35, z), 1.0, true)
			solid(Vector3(1.25, 10, 1.25), Vector3(x, 5, z))
		# A rib from pillar to pillar. Above it there is only darkness.
		for step: int in 18:
			var x: float = -4.25 + step * 0.5
			var low: float = ZoneHall.vault_height(absf(x) + 0.25) + VAULT_LIFT
			var high: float = ZoneHall.vault_height(maxf(absf(x) - 0.25, 0.0)) + VAULT_LIFT + 0.5
			wall.box(Vector3(0.5, high - low, 0.75), Vector3(x, (low + high) * 0.5, z), rng.randf_range(0.7, 0.95))


func _build_stations() -> void:
	for place: Marker3D in $Heroes.get_children():
		# A worn slab to kneel on. Too low to trip over, so it is only a picture.
		band.box(Vector3(1.25, 0.0625, 1.25), place.position + Vector3.UP * 0.03, 0.9, true)
	_build_forge(($Places/Forge as Marker3D).position)
	_build_altar(($Places/Altar as Marker3D).position)
	_build_dummy(($Places/TrainingDummy as Marker3D).position)


## A cold hearth against the left wall and an anvil before it.
func _build_forge(at: Vector3) -> void:
	var hearth: Vector3 = Vector3(-SIDE + 0.75, 0, at.z)
	_solid_wall(Vector3(1.5, 1, 2.5), hearth + Vector3.UP * 0.5)
	for side: int in [-1, 1]:
		wall.box(Vector3(1.25, 1.25, 0.375), hearth + Vector3(-0.125, 1.625, side * 1.0625))
	wall.box(Vector3(1.5, 0.5, 2.75), hearth + Vector3.UP * 2.5, 0.9)
	wall.box(Vector3(1, 6, 1.5), hearth + Vector3(-0.25, 5.75, 0), 0.8)
	for i: int in 9:
		glow_box(Vector3.ONE * rng.randi_range(3, 6) * TEXEL, hearth + Vector3(rng.randf_range(-0.3, 0.4), 1.06, rng.randf_range(-0.7, 0.7)), Color("1b1817"), 0.0)
	var anvil: Vector3 = at + Vector3(0.25, 0, 0)
	_wood.box(Vector3(0.5, 0.5, 0.5), anvil + Vector3.UP * 0.25)
	_iron.box(Vector3(0.3125, 0.1875, 0.3125), anvil + Vector3.UP * 0.59)
	_iron.box(Vector3(0.375, 0.1875, 0.875), anvil + Vector3.UP * 0.78, 1.2)
	solid(Vector3(0.5, 0.9, 0.9), anvil + Vector3.UP * 0.45)
	_wood.box(Vector3(0.625, 0.75, 0.625), Vector3(-SIDE + 0.5, 0.375, at.z + 1.8))
	solid(Vector3(0.625, 0.75, 0.625), Vector3(-SIDE + 0.5, 0.375, at.z + 1.8))


## A bare stone table with dead candles. No blood and no red light: that is the altar of the depths.
func _build_altar(at: Vector3) -> void:
	var table: Vector3 = Vector3(SIDE - 0.75, 0, at.z)
	wall.box(Vector3(1, 0.875, 2), table + Vector3.UP * 0.4375, 1.1)
	band.box(Vector3(1.25, 0.1875, 2.375), table + Vector3.UP * 0.97, 1.1, true)
	band.box(Vector3(0.25, 2.5, 1.5), table + Vector3(0.6, 2.3, 0), 1.0, true)
	solid(Vector3(1.25, 1.0625, 2.375), table + Vector3.UP * 0.53)
	for i: int in 6:
		var height: float = (2 + i * 5 % 4) * TEXEL
		glow_box(Vector3(0.09, height, 0.09), table + Vector3(0.1, 1.0625 + height * 0.5, (i - 2.5) * 0.36), look.trim[0], 0.0)


func _build_dummy(at: Vector3) -> void:
	_wood.box(Vector3(0.1875, 1.75, 0.1875), at + Vector3.UP * 0.875)
	_wood.box(Vector3(0.1875, 0.125, 1.375), at + Vector3.UP * 1.3125)
	_wood.box(Vector3(0.875, 0.125, 0.875), at + Vector3.UP * 0.0625)
	_straw.box(Vector3(0.4375, 0.75, 0.5625), at + Vector3.UP * 1.0625)
	_straw.box(Vector3(0.3125, 0.3125, 0.3125), at + Vector3.UP * 1.6875, 0.9)
	_iron.box(Vector3(0.46875, 0.09375, 0.59375), at + Vector3.UP * 1.0, 0.8)
	solid(Vector3(0.5, 1.8, 0.6), at + Vector3.UP * 0.9)


func _build_candles() -> void:
	for at: Vector3 in STANDS:
		glow_box(Vector3(0.09, 1.3, 0.09), at + Vector3.UP * 0.65, Color("17140f"), 0.0, Basis.IDENTITY, true)
		glow_box(Vector3(0.5, 0.07, 0.5), at + Vector3.UP * 0.035, Color("17140f"), 0.0)
		glow_box(Vector3(0.07, 0.07, 0.8), at + Vector3.UP * 1.3, Color("17140f"), 0.0)
		solid(Vector3(0.3, 1.5, 0.3), at + Vector3.UP * 0.75)
		for i: int in 3:
			_leaning_candle(at + Vector3(0, 1.34, (i - 1) * 0.34), (4 if i == 1 else 2) * TEXEL)
		var light: OmniLight3D = lamp(at + Vector3.UP * 1.95, look.torch_color, stand_energy, 11.0, true)
		light.light_volumetric_fog_energy = 0.6
		flicker(light)
	for index: int in trophies:
		light_trophy(index)


func _leaning_candle(at: Vector3, height: float) -> void:
	var middle: Vector2 = PIT.get_center()
	var draught: Vector3 = Vector3(middle.x - at.x, 0, middle.y - at.z).normalized()
	var lean: Basis = Basis(Vector3.UP.cross(draught), deg_to_rad(flame_lean))
	glow_box(Vector3(0.09, height, 0.09), at + Vector3.UP * height * 0.5, look.trim[0], 0.35)
	_flames.append(glow_box(Vector3(0.05, 0.14, 0.05), at + Vector3.UP * height + lean.y * 0.07, look.torch_color, 6.0, lean))

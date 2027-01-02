class_name CampfireSeat
extends Node3D
## One log at the fire. Shows a seated character, or a sword in the ground while it waits for someone.
## The seat faces -Z.

@export var look: MenuLook
@export var breath_seconds: float = 4.2

var occupied: bool = false:
	set(value):
		occupied = value
		_show_state()

var character: Node3D
var waiting_sword: Node3D
var _spine: Node3D
var _head: Node3D
var _clock: float = 0.0
var _surfaces: MenuSurfaces


func _ready() -> void:
	_surfaces = MenuSurfaces.shared(look)
	_build_log()
	_build_sword()
	_build_character()
	_show_state()


func _process(delta: float) -> void:
	if not occupied:
		return
	_clock += delta
	var breath: float = sin(TAU * _clock / breath_seconds)
	_spine.rotation.x = -0.34 + breath * 0.018
	_spine.position.y = 0.56 + breath * 0.006
	_head.rotation = Vector3(0.08 - breath * 0.02, sin(_clock * 0.31) * 0.16, 0)


func _show_state() -> void:
	if character != null:
		character.visible = occupied
		waiting_sword.visible = not occupied


func _build_log() -> void:
	var wood: PaintedMeshBuilder = _part(MenuSurfaces.Surface.WOOD)
	wood.box(Vector3(1.5, 0.375, 0.4375), Vector3(0, 0.1875, 0.05), 0.85)
	wood.box(Vector3(0.25, 0.1875, 0.1875), Vector3(0.5, 0.42, 0.1), 0.7)
	for side: int in [-1, 1]:
		wood.box(Vector3(0.03, 0.25, 0.3125), Vector3(side * 0.765, 0.1875, 0.05))
	add_child(wood.build())


func _build_sword() -> void:
	waiting_sword = Node3D.new()
	waiting_sword.position = Vector3(-0.25, 0, -0.52)
	waiting_sword.rotation = Vector3(0.1, 0.5, 0.12)
	add_child(waiting_sword)
	_sword(waiting_sword)


## A sword standing on its point at the origin.
func _sword(parent: Node3D) -> void:
	var steel: PaintedMeshBuilder = _part(MenuSurfaces.Surface.STEEL)
	steel.box(Vector3(0.09, 0.85, 0.03), Vector3(0, 0.4, 0))
	steel.box(Vector3(0.03, 0.8, 0.045), Vector3(0, 0.42, 0), 0.55)
	parent.add_child(steel.build(0.45))
	var gold: PaintedMeshBuilder = _part(MenuSurfaces.Surface.GOLD)
	gold.box(Vector3(0.38, 0.065, 0.08), Vector3(0, 0.85, 0))
	gold.box(Vector3(0.1, 0.095, 0.1), Vector3(0, 1.16, 0))
	parent.add_child(gold.build(0.5))
	var grip: PaintedMeshBuilder = _part(MenuSurfaces.Surface.LEATHER)
	grip.box(Vector3(0.05, 0.25, 0.05), Vector3(0, 1.0, 0))
	parent.add_child(grip.build())


func _build_character() -> void:
	character = Node3D.new()
	add_child(character)
	_build_legs()
	_build_torso()
	_build_head()
	_build_arms()
	var resting: Node3D = Node3D.new()
	resting.position = Vector3(0.62, 0.02, -0.3)
	resting.rotation = Vector3(0.35, 0.3, 0.0)
	character.add_child(resting)
	_sword(resting)


func _build_legs() -> void:
	var cloth: PaintedMeshBuilder = _part(MenuSurfaces.Surface.CLOTH)
	var steel: PaintedMeshBuilder = _part(MenuSurfaces.Surface.STEEL)
	cloth.box(Vector3(0.4, 0.22, 0.3), Vector3(0, 0.5, 0), 0.65)
	for side: int in [-1, 1]:
		var knee: Vector3 = Vector3(side * 0.17, 0.53, -0.46)
		cloth.box(Vector3(0.18, 0.18, 0.46), Vector3(side * 0.15, 0.53, -0.2), 0.55)
		steel.box(Vector3(0.19, 0.44, 0.19), Vector3(knee.x, 0.3, knee.z), 0.65)
		steel.box(Vector3(0.22, 0.16, 0.08), Vector3(knee.x, 0.54, knee.z - 0.1))
		steel.box(Vector3(0.18, 0.12, 0.32), Vector3(knee.x, 0.06, knee.z - 0.06), 0.4)
	character.add_child(cloth.build())
	character.add_child(steel.build(0.55))


func _build_torso() -> void:
	_spine = Node3D.new()
	_spine.position = Vector3(0, 0.56, 0)
	_spine.rotation.x = -0.34
	character.add_child(_spine)
	var leather: PaintedMeshBuilder = _part(MenuSurfaces.Surface.LEATHER)
	leather.box(Vector3(0.34, 0.2, 0.24), Vector3(0, 0.06, 0), 0.7)
	_spine.add_child(leather.build())
	var steel: PaintedMeshBuilder = _part(MenuSurfaces.Surface.STEEL)
	steel.box(Vector3(0.45, 0.44, 0.29), Vector3(0, 0.32, 0), 0.9)
	steel.box(Vector3(0.34, 0.26, 0.05), Vector3(0, 0.38, -0.16))
	steel.box(Vector3(0.3, 0.09, 0.3), Vector3(0, 0.575, 0), 0.5)
	var gold: PaintedMeshBuilder = _part(MenuSurfaces.Surface.GOLD)
	for side: int in [-1, 1]:
		steel.box(Vector3(0.22, 0.16, 0.32), Vector3(side * 0.32, 0.5, 0), 0.95)
		gold.box(Vector3(0.24, 0.05, 0.35), Vector3(side * 0.32, 0.41, 0))
	_spine.add_child(steel.build(0.5))
	_spine.add_child(gold.build(0.5))
	# The tabard in front and the cape behind.
	var cloth: PaintedMeshBuilder = _part(MenuSurfaces.Surface.CLOTH)
	cloth.box(Vector3(0.13, 0.42, 0.03), Vector3(0, 0.28, -0.195))
	cloth.box(Vector3(0.5, 0.3, 0.06), Vector3(0, 0.44, 0.185))
	cloth.box(Vector3(0.56, 0.36, 0.07), Vector3(0, 0.13, 0.215), 0.8)
	_spine.add_child(cloth.build())


func _build_head() -> void:
	_head = Node3D.new()
	_head.position = Vector3(0, 0.6, 0)
	_spine.add_child(_head)
	var steel: PaintedMeshBuilder = _part(MenuSurfaces.Surface.STEEL)
	steel.box(Vector3(0.36, 0.36, 0.36), Vector3(0, 0.19, 0))
	steel.box(Vector3(0.39, 0.07, 0.39), Vector3(0, 0.3, 0), 0.7)
	# The slit of the visor: too dark to see a face.
	steel.box(Vector3(0.28, 0.06, 0.03), Vector3(0, 0.21, -0.18), 0.01)
	_head.add_child(steel.build(0.5))
	var gold: PaintedMeshBuilder = _part(MenuSurfaces.Surface.GOLD)
	gold.box(Vector3(0.05, 0.2, 0.04), Vector3(0, 0.11, -0.185))
	_head.add_child(gold.build(0.5))
	var crest: PaintedMeshBuilder = _part(MenuSurfaces.Surface.CLOTH)
	crest.box(Vector3(0.07, 0.13, 0.34), Vector3(0, 0.43, 0.02))
	crest.box(Vector3(0.06, 0.24, 0.1), Vector3(0, 0.32, 0.22))
	_head.add_child(crest.build())


## Elbows rest on the knees, hands hang toward the fire.
func _build_arms() -> void:
	var cloth: PaintedMeshBuilder = _part(MenuSurfaces.Surface.CLOTH)
	var steel: PaintedMeshBuilder = _part(MenuSurfaces.Surface.STEEL)
	var gloves: PaintedMeshBuilder = _part(MenuSurfaces.Surface.LEATHER)
	for side: int in [-1, 1]:
		var shoulder: Vector3 = Vector3(side * 0.32, 1.02, -0.14)
		var elbow: Vector3 = Vector3(side * 0.25, 0.7, -0.42)
		var hand: Vector3 = Vector3(side * 0.06, 0.72, -0.68)
		_limb(cloth, shoulder, elbow, 0.15, 0.9)
		_limb(steel, elbow, hand, 0.17, 0.8)
		gloves.box(Vector3(0.12, 0.11, 0.13), hand)
	character.add_child(cloth.build())
	character.add_child(steel.build(0.55))
	character.add_child(gloves.build())


func _limb(part: PaintedMeshBuilder, from: Vector3, to: Vector3, width: float, light: float) -> void:
	var along: Vector3 = to - from
	part.turned_box(Vector3(width, width, along.length() + width * 0.5), Transform3D(Basis.looking_at(along), (from + to) * 0.5), light)


func _part(surface: MenuSurfaces.Surface) -> PaintedMeshBuilder:
	return _surfaces.character_blocks(surface)

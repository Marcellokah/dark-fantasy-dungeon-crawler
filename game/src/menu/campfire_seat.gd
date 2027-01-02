class_name CampfireSeat
extends Node3D
## One log at the fire. Shows a seated character, or a sword in the ground while it waits for someone.
## The seat faces -Z.

const STEEL: Color = Color("7c8799")
const LEATHER: Color = Color("3b271a")
const GOLD: Color = Color("a07c36")

@export var cloth: Color = Color("6b1a20")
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


func _ready() -> void:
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
	var wood: BlockMeshBuilder = BlockMeshBuilder.new(31)
	wood.box(Vector3(1.5, 0.375, 0.4375), _at(0, 0.1875, 0.05), Color("3a281b"))
	wood.box(Vector3(0.25, 0.1875, 0.1875), _at(0.5, 0.42, 0.1), Color("33231a"))
	for side: int in [-1, 1]:
		wood.box(Vector3(0.03, 0.25, 0.3125), _at(side * 0.765, 0.1875, 0.05), Color("7a5c3c"))
	add_child(wood.build())


func _build_sword() -> void:
	waiting_sword = Node3D.new()
	waiting_sword.position = Vector3(-0.25, 0, -0.52)
	waiting_sword.rotation = Vector3(0.1, 0.5, 0.12)
	add_child(waiting_sword)
	_sword(waiting_sword)


## A sword standing on its point at the origin.
func _sword(parent: Node3D) -> void:
	var steel: BlockMeshBuilder = _part(32)
	steel.box(Vector3(0.09, 0.85, 0.03), _at(0, 0.4, 0), Color("98a3b5"))
	steel.box(Vector3(0.03, 0.8, 0.045), _at(0, 0.42, 0), Color("6d7788"))
	parent.add_child(steel.build(0.35, 0.3))
	var hilt: BlockMeshBuilder = _part(33)
	hilt.box(Vector3(0.38, 0.065, 0.08), _at(0, 0.85, 0), GOLD)
	hilt.box(Vector3(0.05, 0.25, 0.05), _at(0, 1.0, 0), LEATHER)
	hilt.box(Vector3(0.1, 0.095, 0.1), _at(0, 1.16, 0), GOLD)
	parent.add_child(hilt.build(0.5))


func _build_character() -> void:
	character = Node3D.new()
	add_child(character)
	var legs: BlockMeshBuilder = _part(34)
	legs.box(Vector3(0.4, 0.22, 0.3), _at(0, 0.5, 0), cloth.darkened(0.2))
	for side: int in [-1, 1]:
		var knee: Vector3 = Vector3(side * 0.17, 0.53, -0.46)
		legs.box(Vector3(0.18, 0.18, 0.46), _at(side * 0.15, 0.53, -0.2), cloth.darkened(0.25))
		legs.box(Vector3(0.19, 0.44, 0.19), _at(knee.x, 0.3, knee.z), STEEL.darkened(0.1))
		legs.box(Vector3(0.22, 0.16, 0.08), _at(knee.x, 0.54, knee.z - 0.1), STEEL.lightened(0.14))
		legs.box(Vector3(0.18, 0.12, 0.32), _at(knee.x, 0.06, knee.z - 0.06), STEEL.darkened(0.35))
	character.add_child(legs.build(0.55, 0.1))

	_spine = Node3D.new()
	_spine.position = Vector3(0, 0.56, 0)
	_spine.rotation.x = -0.34
	character.add_child(_spine)
	var torso: BlockMeshBuilder = _part(35)
	torso.box(Vector3(0.34, 0.2, 0.24), _at(0, 0.06, 0), LEATHER.darkened(0.2))
	torso.box(Vector3(0.45, 0.44, 0.29), _at(0, 0.32, 0), STEEL)
	torso.box(Vector3(0.34, 0.26, 0.05), _at(0, 0.38, -0.16), STEEL.lightened(0.14))
	torso.box(Vector3(0.13, 0.42, 0.03), _at(0, 0.28, -0.195), cloth)
	torso.box(Vector3(0.3, 0.09, 0.3), _at(0, 0.575, 0), STEEL.darkened(0.25))
	for side: int in [-1, 1]:
		torso.box(Vector3(0.22, 0.16, 0.32), _at(side * 0.32, 0.5, 0), STEEL.lightened(0.1))
		torso.box(Vector3(0.24, 0.05, 0.35), _at(side * 0.32, 0.41, 0), GOLD)
	_spine.add_child(torso.build(0.45, 0.15))
	var cape: BlockMeshBuilder = _part(36)
	cape.box(Vector3(0.5, 0.3, 0.06), _at(0, 0.44, 0.185), cloth)
	cape.box(Vector3(0.56, 0.36, 0.07), _at(0, 0.13, 0.215), cloth.darkened(0.1))
	_spine.add_child(cape.build(0.95))

	_head = Node3D.new()
	_head.position = Vector3(0, 0.6, 0)
	_spine.add_child(_head)
	var helmet: BlockMeshBuilder = _part(37)
	helmet.box(Vector3(0.36, 0.36, 0.36), _at(0, 0.19, 0), STEEL.lightened(0.08))
	helmet.box(Vector3(0.39, 0.07, 0.39), _at(0, 0.3, 0), STEEL.darkened(0.1))
	helmet.box(Vector3(0.28, 0.06, 0.03), _at(0, 0.21, -0.18), Color("08080a"))
	helmet.box(Vector3(0.05, 0.2, 0.04), _at(0, 0.11, -0.185), GOLD)
	helmet.box(Vector3(0.07, 0.13, 0.34), _at(0, 0.43, 0.02), cloth.lightened(0.05))
	helmet.box(Vector3(0.06, 0.24, 0.1), _at(0, 0.32, 0.22), cloth.lightened(0.05))
	_head.add_child(helmet.build(0.45, 0.15))

	# Elbows rest on the knees, hands hang toward the fire.
	var arms: BlockMeshBuilder = _part(38)
	for side: int in [-1, 1]:
		var shoulder: Vector3 = Vector3(side * 0.32, 1.02, -0.14)
		var elbow: Vector3 = Vector3(side * 0.25, 0.7, -0.42)
		var hand: Vector3 = Vector3(side * 0.06, 0.72, -0.68)
		_limb(arms, shoulder, elbow, 0.15, cloth)
		_limb(arms, elbow, hand, 0.17, STEEL)
		arms.box(Vector3(0.12, 0.11, 0.13), _at(hand.x, hand.y, hand.z), LEATHER)
	character.add_child(arms.build(0.55, 0.05))

	var resting: Node3D = Node3D.new()
	resting.position = Vector3(0.62, 0.02, -0.3)
	resting.rotation = Vector3(0.35, 0.3, 0.0)
	character.add_child(resting)
	_sword(resting)


func _limb(part: BlockMeshBuilder, from: Vector3, to: Vector3, width: float, color: Color) -> void:
	var along: Vector3 = to - from
	part.box(Vector3(width, width, along.length() + width * 0.5), Transform3D(Basis.looking_at(along), (from + to) * 0.5), color)


func _part(random_seed: int) -> BlockMeshBuilder:
	return BlockMeshBuilder.new(random_seed, BlockMeshBuilder.CHARACTER_DENSITY)


func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))

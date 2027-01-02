class_name BlockFigure
extends Node3D
## A figure made of blocks that turn around joints. It stands on the ground and looks along -Z.
## A pose gives the rotation of the joints in degrees; joints it leaves out are straight.
## Limbs hang down when straight. Positive X raises them forward, positive Y turns to the left.

## Not a joint: moves the hips, in meters.
const SHIFT: StringName = &"shift"

var _joints: Dictionary[StringName, Node3D] = {}
var _hips: Vector3 = Vector3.ZERO
var _shown: Dictionary[StringName, Vector3] = {}
var _parents: Dictionary[StringName, StringName] = {}
## The place and size of every block by joint.
var _boxes: Dictionary[StringName, Array] = {}
var _paints: Dictionary[StringName, Texture2D] = {}
var _roughness: Dictionary[StringName, float] = {}
## The blocks of every joint by paint, merged to draw fewer meshes.
var _blocks: Dictionary[StringName, Dictionary] = {}


## The first joint is the hips, which carry everything else.
func add_joint(joint: StringName, at: Vector3, parent: StringName = &"") -> void:
	var node: Node3D = Node3D.new()
	node.name = joint
	node.position = at
	if _joints.is_empty():
		_hips = at
		add_child(node)
	else:
		_joints[parent].add_child(node)
	_joints[joint] = node
	_parents[joint] = parent


func add_paint(paint: StringName, texture: Texture2D, roughness: float = 1.0) -> void:
	_paints[paint] = texture
	_roughness[paint] = roughness


## Collects a painted block. It appears with merge_blocks().
func add_block(joint: StringName, paint: StringName, size: Vector3, center: Vector3, light: float = 1.0) -> void:
	var paints: Dictionary = _blocks.get_or_add(joint, {})
	if not paints.has(paint):
		paints[paint] = PaintedMeshBuilder.new(_paints[paint], PaintedMeshBuilder.CHARACTER_DENSITY)
	var blocks: PaintedMeshBuilder = paints[paint]
	blocks.box(size, center, light)
	_boxes.get_or_add(joint, []).append(AABB(center - size * 0.5, size))


func merge_blocks() -> void:
	for joint: StringName in _blocks:
		for paint: StringName in _blocks[joint]:
			var blocks: PaintedMeshBuilder = _blocks[joint][paint]
			joint_node(joint).add_child(blocks.build(_roughness[paint]))
	_blocks.clear()


func joint_node(joint: StringName) -> Node3D:
	return _joints[joint]


func shown_pose() -> Dictionary[StringName, Vector3]:
	return _shown


func show_pose(pose: Dictionary[StringName, Vector3]) -> void:
	_shown = pose
	for joint: StringName in _joints:
		_joints[joint].rotation_degrees = pose.get(joint, Vector3.ZERO)
	_joints.values()[0].position = _hips + pose.get(SHIFT, Vector3.ZERO)


## Goes a part of the way to the pose, the same at any frame rate.
func settle(pose: Dictionary[StringName, Vector3], speed: float, delta: float) -> void:
	show_pose(blend(shown_pose(), pose, 1.0 - exp(-speed * delta)))


## Where the joints would be in this pose, seen from the figure.
func joint_places(pose: Dictionary[StringName, Vector3]) -> Dictionary[StringName, Transform3D]:
	var places: Dictionary[StringName, Transform3D] = {}
	for joint: StringName in _joints:
		var angles: Vector3 = pose.get(joint, Vector3.ZERO)
		var turned: Basis = Basis.from_euler(Vector3(deg_to_rad(angles.x), deg_to_rad(angles.y), deg_to_rad(angles.z)))
		if places.is_empty():
			places[joint] = Transform3D(turned, _hips + pose.get(SHIFT, Vector3.ZERO))
		else:
			places[joint] = places[_parents[joint]] * Transform3D(turned, _joints[joint].position)
	return places


## The height of the lowest corner in this pose, above the ground the figure stands on.
func lowest_point(pose: Dictionary[StringName, Vector3], left_out: Array[StringName] = []) -> float:
	var places: Dictionary[StringName, Transform3D] = joint_places(pose)
	var lowest: float = INF
	for joint: StringName in _boxes:
		if joint in left_out:
			continue
		var place: Transform3D = places[joint]
		# How much each side of a block adds to its height.
		var heights: Vector3 = Vector3(place.basis.x.y, place.basis.y.y, place.basis.z.y).abs()
		for block: AABB in _boxes[joint]:
			lowest = minf(lowest, (place * block.get_center()).y - heights.dot(block.size) * 0.5)
	return lowest


static func blend(from: Dictionary[StringName, Vector3], to: Dictionary[StringName, Vector3],
		share: float) -> Dictionary[StringName, Vector3]:
	var mixed: Dictionary[StringName, Vector3] = {}
	for joint: StringName in from:
		mixed[joint] = from[joint].lerp(to.get(joint, Vector3.ZERO), share)
	for joint: StringName in to:
		if not from.has(joint):
			mixed[joint] = Vector3.ZERO.lerp(to[joint], share)
	return mixed

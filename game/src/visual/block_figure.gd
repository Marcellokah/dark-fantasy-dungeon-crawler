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


func joint_node(joint: StringName) -> Node3D:
	return _joints[joint]


func shown_pose() -> Dictionary[StringName, Vector3]:
	return _shown


func show_pose(pose: Dictionary[StringName, Vector3]) -> void:
	_shown = pose
	for joint: StringName in _joints:
		_joints[joint].rotation_degrees = pose.get(joint, Vector3.ZERO)
	_joints.values()[0].position = _hips + pose.get(SHIFT, Vector3.ZERO)


static func blend(from: Dictionary[StringName, Vector3], to: Dictionary[StringName, Vector3],
		share: float) -> Dictionary[StringName, Vector3]:
	var mixed: Dictionary[StringName, Vector3] = {}
	for joint: StringName in from:
		mixed[joint] = from[joint].lerp(to.get(joint, Vector3.ZERO), share)
	for joint: StringName in to:
		if not from.has(joint):
			mixed[joint] = Vector3.ZERO.lerp(to[joint], share)
	return mixed

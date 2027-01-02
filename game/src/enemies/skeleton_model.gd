class_name SkeletonModel
extends ActionFigure
## A skeleton in rags with a rusty sword. Other kinds of skeletons change the colors and the scale.

## The painter takes the seed from here.
@export var look: ZoneLook
@export_group("Colors")
## From light to dark, three of each.
@export var bone: PackedColorArray = []
@export var rust: PackedColorArray = []
@export var rags: PackedColorArray = []
@export var eye_color: Color = Color(1.0, 0.45, 0.2)
@export_group("")

var _enemy: Enemy = null


func _ready() -> void:
	var painter: SurfacePainter = SurfacePainter.new(look)
	add_paint(&"bone", painter.blotches(bone))
	add_paint(&"rust", painter.blotches(rust), 0.7)
	add_paint(&"rags", painter.blotches(rags))
	_build_joints()
	_build_body()
	_build_limbs()
	_build_sword()
	merge_blocks()
	_add_eyes()
	show_pose(SkeletonPoses.STAND)


func show_enemy(enemy: Enemy) -> void:
	_enemy = enemy
	follow(enemy.brain.runner)


func _process(delta: float) -> void:
	if _enemy != null and not _enemy.brain.runner.paused:
		update(delta)


func update(delta: float) -> void:
	var brain: EnemyBrain = _enemy.brain
	# First, because the time of a stagger stands still in the dead.
	if brain.is_dead():
		settle(SkeletonPoses.DEAD, fall_speed, delta)
	elif brain.is_defenceless():
		settle(SkeletonPoses.DEFENCELESS, hurt_speed, delta)
	elif brain.runner.is_staggered():
		settle(SkeletonPoses.HURT, hurt_speed, delta)
	elif brain.runner.current == null:
		settle(stance(SkeletonPoses.STAND, brain.velocity, brain.rules.speed, delta), settle_speed, delta)
	else:
		var id: StringName = brain.runner.current.id
		show_pose(acting(brain.runner, SkeletonPoses.windup(id), SkeletonPoses.strike(id), SkeletonPoses.STAND))


func _build_joints() -> void:
	add_joint(&"hips", Vector3(0, 0.86, 0))
	add_joint(&"torso", Vector3(0, 0.04, 0), &"hips")
	add_joint(&"head", Vector3(0, 0.53, -0.02), &"torso")
	for side: StringName in [&"right", &"left"]:
		var x: float = 1.0 if side == &"right" else -1.0
		add_joint(StringName("arm_" + side), Vector3(x * 0.25, 0.43, 0), &"torso")
		add_joint(StringName("forearm_" + side), Vector3(0, -0.29, 0), StringName("arm_" + side))
		add_joint(StringName("leg_" + side), Vector3(x * 0.11, -0.02, 0), &"hips")
		add_joint(StringName("shin_" + side), Vector3(0, -0.42, 0), StringName("leg_" + side))
	add_joint(&"sword", Vector3(0, -0.32, 0), &"forearm_right")


func _build_body() -> void:
	add_block(&"hips", &"bone", Vector3(0.28, 0.09, 0.16), Vector3(0, 0, 0), 0.9)
	add_block(&"hips", &"rags", Vector3(0.25, 0.34, 0.03), Vector3(0, -0.17, -0.09))
	add_block(&"hips", &"rags", Vector3(0.28, 0.28, 0.03), Vector3(0, -0.14, 0.09), 0.8)
	add_block(&"torso", &"bone", Vector3(0.06, 0.5, 0.06), Vector3(0, 0.25, 0.06), 0.75)
	# Ribs with dark gaps between them.
	for row: int in 3:
		var width: float = 0.34 - 0.03 * (2 - row)
		var y: float = 0.2 + 0.1 * row
		add_block(&"torso", &"bone", Vector3(width, 0.06, 0.03), Vector3(0, y, -0.1))
		for side: float in [-1.0, 1.0]:
			add_block(&"torso", &"bone", Vector3(0.03, 0.06, 0.19), Vector3(side * (width * 0.5 - 0.015), y, 0), 0.85)
	add_block(&"torso", &"bone", Vector3(0.06, 0.28, 0.03), Vector3(0, 0.31, -0.12))
	add_block(&"torso", &"bone", Vector3(0.47, 0.06, 0.09), Vector3(0, 0.46, 0.01))
	add_block(&"torso", &"rust", Vector3(0.19, 0.09, 0.22), Vector3(0.27, 0.49, 0), 0.9)
	add_block(&"torso", &"rags", Vector3(0.38, 0.34, 0.03), Vector3(-0.03, 0.32, 0.12), 0.9)
	add_block(&"head", &"bone", Vector3(0.25, 0.22, 0.28), Vector3(0, 0.17, 0))
	add_block(&"head", &"bone", Vector3(0.19, 0.06, 0.06), Vector3(0, 0.03, -0.1), 0.9)
	for side: float in [-1.0, 1.0]:
		add_block(&"head", &"rags", Vector3(0.08, 0.08, 0.02), Vector3(side * 0.06, 0.17, -0.14), 0.15)
	add_block(&"head", &"rags", Vector3(0.03, 0.05, 0.02), Vector3(0, 0.1, -0.14), 0.15)
	add_block(&"head", &"rust", Vector3(0.28, 0.08, 0.31), Vector3(0, 0.27, 0.01), 0.8)


func _build_limbs() -> void:
	for side: StringName in [&"right", &"left"]:
		var arm: StringName = StringName("arm_" + side)
		var forearm: StringName = StringName("forearm_" + side)
		var leg: StringName = StringName("leg_" + side)
		var shin: StringName = StringName("shin_" + side)
		add_block(arm, &"bone", Vector3(0.08, 0.28, 0.08), Vector3(0, -0.13, 0), 0.9)
		add_block(arm, &"bone", Vector3(0.1, 0.06, 0.1), Vector3(0, -0.28, 0))
		add_block(forearm, &"bone", Vector3(0.07, 0.26, 0.07), Vector3(0, -0.14, 0), 0.95)
		add_block(forearm, &"bone", Vector3(0.09, 0.09, 0.09), Vector3(0, -0.31, 0), 0.85)
		add_block(leg, &"bone", Vector3(0.09, 0.4, 0.09), Vector3(0, -0.2, 0), 0.85)
		add_block(leg, &"bone", Vector3(0.12, 0.08, 0.12), Vector3(0, -0.41, -0.01))
		add_block(shin, &"bone", Vector3(0.08, 0.36, 0.08), Vector3(0, -0.19, 0), 0.9)
		add_block(shin, &"bone", Vector3(0.11, 0.06, 0.25), Vector3(0, -0.39, -0.06), 0.75)


func _build_sword() -> void:
	add_block(&"sword", &"rags", Vector3(0.05, 0.05, 0.19), Vector3(0, 0, 0))
	add_block(&"sword", &"rust", Vector3(0.06, 0.25, 0.06), Vector3(0, 0, -0.12), 0.8)
	# Chipped: the edge jumps in and out.
	add_block(&"sword", &"rust", Vector3(0.03, 0.09, 0.4), Vector3(0, 0, -0.34), 1.2)
	add_block(&"sword", &"rust", Vector3(0.03, 0.06, 0.16), Vector3(0, 0.01, -0.62), 1.1)
	add_block(&"sword", &"rust", Vector3(0.03, 0.09, 0.34), Vector3(0, 0, -0.87), 1.2)
	add_block(&"sword", &"rust", Vector3(0.03, 0.05, 0.1), Vector3(0, -0.02, -1.09), 1.2)


## Two small glowing pixels, so it can be seen in the dark and where it looks.
func _add_eyes() -> void:
	var glow: StandardMaterial3D = StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = eye_color
	var eye: BoxMesh = BoxMesh.new()
	eye.size = Vector3(0.03, 0.03, 0.01)
	eye.material = glow
	for side: float in [-1.0, 1.0]:
		var mesh: MeshInstance3D = MeshInstance3D.new()
		mesh.mesh = eye
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.position = Vector3(side * 0.06, 0.17, -0.153)
		joint_node(&"head").add_child(mesh)

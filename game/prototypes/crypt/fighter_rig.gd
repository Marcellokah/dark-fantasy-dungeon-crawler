class_name FighterRig
extends Node3D
## Blocky pixel art humanoid made of code, with procedural animation. Joints ease
## toward target poses, so every transition is smooth. Forward is -Z.

const JOINTS: Array[StringName] = [&"hips", &"spine", &"head", &"arm_l", &"arm_r", &"fore_l", &"fore_r", &"leg_l", &"leg_r", &"shin_l", &"shin_r"]
const TRAIL_POINTS: int = 14
## Joint, offset and radius of the body parts that can touch the floor in a roll.
const ROLL_POINTS: Array[Array] = [
	[&"head", Vector3(0, 0.25, 0.05), 0.26],
	[&"spine", Vector3(0, 0.45, 0), 0.2],
	[&"shin_l", Vector3(0, -0.4, 0), 0.12],
	[&"shin_r", Vector3(0, -0.4, 0), 0.12],
]
const LEATHER: Color = Color("3b271a")
const GOLD: Color = Color("a07c36")
const RUST: Color = Color("6e3a22")
const PLUME: Color = Color("7d1a20")

var joints: Dictionary[StringName, Node3D] = {}
var blade_base: Node3D
var blade_tip: Node3D
var _pose: Dictionary[StringName, Vector3] = {}
var _drop: float = 0.0
var _phase: float = 0.0
var _clock: float = 0.0
var _stiffness: float = 14.0
var _pivot: Node3D
var _trail: ImmediateMesh = ImmediateMesh.new()
var _trail_node: MeshInstance3D
var _trail_points: Array[PackedVector3Array] = []
var _trail_color: Color = Color(1.0, 0.75, 0.45)
var _flash: float = 0.0
var _flash_material: StandardMaterial3D = StandardMaterial3D.new()


func build(is_player: bool, bulky: bool = false) -> void:
	var metal: Color = Color("7c8799") if is_player else Color("5a4a42")
	var cloth: Color = Color("6b1a20") if is_player else Color("3b3040")
	var bone: Color = Color("c4b894")
	_pivot = Node3D.new()
	_pivot.position.y = 0.95
	add_child(_pivot)
	_joint(&"hips", _pivot, Vector3.ZERO)
	_joint(&"spine", joints[&"hips"], Vector3(0, 0.12, 0))
	_joint(&"head", joints[&"spine"], Vector3(0, 0.56, 0))
	for side: int in [-1, 1]:
		var suffix: String = "l" if side < 0 else "r"
		_joint(StringName("arm_" + suffix), joints[&"spine"], Vector3(0.29 * side, 0.46, 0))
		_joint(StringName("fore_" + suffix), joints[StringName("arm_" + suffix)], Vector3(0, -0.3, 0))
		_joint(StringName("leg_" + suffix), joints[&"hips"], Vector3(0.12 * side, -0.03, 0))
		_joint(StringName("shin_" + suffix), joints[StringName("leg_" + suffix)], Vector3(0, -0.43, 0))

	_build_body(is_player, bulky, metal, cloth, bone)
	if is_player:
		_add_cape(cloth)
	_add_weapon(1.35 if bulky else 1.0, is_player)
	if bulky:
		_trail_color = Color(1.0, 0.35, 0.12)
	_flash_material.albedo_color = Color(1, 1, 1, 0)
	_flash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_add_trail()
	_target_idle()
	for joint: StringName in JOINTS:
		joints[joint].rotation = _pose[joint]


func _build_body(is_player: bool, bulky: bool, metal: Color, cloth: Color, bone: Color) -> void:
	var armored: bool = is_player or bulky
	var shine: float = 0.15 if armored else 0.0
	var part: PixelBatch = _part(3)
	if armored:
		part.box(Vector3(0.38, 0.2, 0.26), _at(0, 0.0, 0), cloth)
		part.box(Vector3(0.41, 0.07, 0.29), _at(0, 0.09, 0), LEATHER)
		part.box(Vector3(0.1, 0.1, 0.03), _at(0, 0.09, -0.15), GOLD if is_player else RUST)
		for side: int in [-1, 1]:
			part.box(Vector3(0.14, 0.2, 0.31), _at(0.15 * side, -0.1, -0.02), metal.darkened(0.15))
		part.box(Vector3(0.15, 0.34, 0.04), _at(0, -0.15, -0.15), cloth)
	else:
		part.box(Vector3(0.28, 0.1, 0.16), _at(0, 0.02, 0), bone.darkened(0.2))
		part.box(Vector3(0.3, 0.26, 0.19), _at(0, -0.1, 0), cloth)
	_attach(part, &"hips", 0.85, 0.0)

	part = _part(4)
	if armored:
		part.box(Vector3(0.3, 0.24, 0.2), _at(0, 0.0, 0), LEATHER.darkened(0.2))
		part.box(Vector3(0.44, 0.46, 0.28), _at(0, 0.28, 0), metal)
		part.box(Vector3(0.34, 0.26, 0.05), _at(0, 0.36, -0.155), metal.lightened(0.14))
		part.box(Vector3(0.13, 0.4, 0.03), _at(0, 0.24, -0.19), cloth)
		part.box(Vector3(0.3, 0.09, 0.3), _at(0, 0.53, 0), metal.darkened(0.25))
		for side: int in [-1, 1]:
			part.box(Vector3(0.22, 0.15, 0.31), _at(0.31 * side, 0.5, 0), metal.lightened(0.1))
			part.box(Vector3(0.24, 0.05, 0.34), _at(0.31 * side, 0.41, 0), GOLD if is_player else RUST)
			if bulky:
				part.box(Vector3(0.07, 0.2, 0.07), _at(0.36 * side, 0.66, 0), bone)
	else:
		part.box(Vector3(0.09, 0.66, 0.09), _at(0, 0.19, 0.03), bone.darkened(0.15))
		for row: int in 3:
			part.box(Vector3(0.36 - row * 0.05, 0.065, 0.22), _at(0, 0.45 - row * 0.115, 0), bone.darkened(0.06 * row))
		part.box(Vector3(0.5, 0.08, 0.13), _at(0, 0.5, 0), bone)
		part.box(Vector3(0.18, 0.34, 0.25), _at(-0.14, 0.34, 0), cloth)
	_attach(part, &"spine", 0.45 if armored else 0.9, shine)

	part = _part(5)
	if armored:
		part.box(Vector3(0.36, 0.36, 0.36), _at(0, 0.19, 0), metal.lightened(0.08))
		part.box(Vector3(0.39, 0.07, 0.39), _at(0, 0.3, 0), metal.darkened(0.1))
		part.box(Vector3(0.28, 0.06, 0.03), _at(0, 0.21, -0.18), Color("08080a"))
		part.box(Vector3(0.05, 0.2, 0.04), _at(0, 0.11, -0.185), GOLD if is_player else RUST)
		for side: int in [-1, 1]:
			part.box(Vector3(0.03, 0.03, 0.02), _at(0.08 * side, 0.09, -0.185), Color("08080a"))
			if bulky:
				part.box(Vector3(0.16, 0.08, 0.09), _at(0.25 * side, 0.32, 0), bone)
				part.box(Vector3(0.08, 0.2, 0.08), _at(0.31 * side, 0.44, 0), bone.lightened(0.1))
		if is_player:
			part.box(Vector3(0.07, 0.13, 0.34), _at(0, 0.43, 0.02), PLUME)
			part.box(Vector3(0.06, 0.24, 0.1), _at(0, 0.32, 0.22), PLUME)
	else:
		part.box(Vector3(0.34, 0.27, 0.34), _at(0, 0.21, 0), bone)
		part.box(Vector3(0.25, 0.09, 0.27), _at(0, 0.035, -0.02), bone.darkened(0.12))
		part.box(Vector3(0.04, 0.06, 0.02), _at(0, 0.13, -0.17), Color("14100c"))
		for side: int in [-1, 1]:
			part.box(Vector3(0.1, 0.1, 0.02), _at(0.085 * side, 0.21, -0.17), Color("14100c"))
			part.box(Vector3(0.03, 0.05, 0.02), _at(0.05 * side, 0.05, -0.155), Color("14100c"))
	_attach(part, &"head", 0.45 if armored else 0.9, shine)
	if not is_player:
		var eyes: PixelBatch = _part(6)
		for side: int in [-1, 1]:
			eyes.box(Vector3(0.05, 0.035, 0.02), _at(0.08 * side, 0.21, -0.19), Color("ff5a1f") if bulky else Color("7fd6ff"))
		joints[&"head"].add_child(eyes.build(1.0, 0.0, 6.0))

	for suffix: String in ["l", "r"]:
		var wide: float = 1.0 if armored else 0.55
		part = _part(7)
		part.box(Vector3(0.15 * wide, 0.3, 0.16 * wide), _at(0, -0.15, 0), cloth if armored else bone)
		_attach(part, StringName("arm_" + suffix), 0.8, 0.0)
		part = _part(8)
		part.box(Vector3(0.17 * wide, 0.22, 0.18 * wide), _at(0, -0.12, 0), metal if armored else bone.darkened(0.08))
		part.box(Vector3(0.13, 0.11, 0.14), _at(0, -0.28, 0), LEATHER if armored else bone.darkened(0.15))
		_attach(part, StringName("fore_" + suffix), 0.5, shine)
		part = _part(9)
		part.box(Vector3(0.18 * wide, 0.43, 0.2 * wide), _at(0, -0.21, 0), cloth.darkened(0.2) if armored else bone)
		_attach(part, StringName("leg_" + suffix), 0.85, 0.0)
		part = _part(10)
		part.box(Vector3(0.19 * wide, 0.36, 0.21 * wide), _at(0, -0.18, 0), metal if armored else bone.darkened(0.08))
		part.box(Vector3(0.18 if armored else 0.12, 0.11, 0.28), _at(0, -0.42, -0.04), metal.darkened(0.3) if armored else bone.darkened(0.2))
		if armored:
			part.box(Vector3(0.14, 0.1, 0.05), _at(0, -0.01, -0.12), metal.lightened(0.14))
		_attach(part, StringName("shin_" + suffix), 0.5, shine)


func flash() -> void:
	_flash = 1.0


func animate_move(delta: float, speed: float, local_direction: Vector3) -> void:
	_target_idle()
	_stiffness = 13.0
	var stride: float = clampf(speed / 5.0, 0.0, 1.3)
	if stride > 0.05:
		_phase += delta * (4.0 + speed * 1.55)
		var swing: float = sin(_phase) * 0.75 * stride
		var side: float = local_direction.x
		_pose[&"leg_l"] = Vector3(swing, 0, side * 0.15)
		_pose[&"leg_r"] = Vector3(-swing, 0, side * 0.15)
		_pose[&"shin_l"].x = -0.25 - maxf(cos(_phase), 0.0) * 0.95 * stride
		_pose[&"shin_r"].x = -0.25 - maxf(-cos(_phase), 0.0) * 0.95 * stride
		_pose[&"arm_l"].x = 0.2 - swing * 0.7
		_pose[&"arm_r"].x += swing * 0.3
		_pose[&"spine"] = Vector3(-0.1 - 0.16 * stride, swing * 0.16, -side * 0.1)
		_pose[&"hips"].y = -swing * 0.12
		_drop = absf(cos(_phase)) * 0.05 * stride
	_apply(delta)


func animate_attack(delta: float, move: AttackMove, time: float) -> void:
	_target_idle()
	var strike: float = 0.0
	if time < move.windup:
		_stiffness = 11.0 if move.windup > 0.35 else 18.0
	else:
		_stiffness = 30.0
		strike = smoothstep(0.0, move.active + 0.06, time - move.windup)
	match move.style:
		AttackMove.Style.OVERHEAD:
			_pose[&"arm_r"] = Vector3(lerpf(2.9, 0.55, strike), 0.15 * strike, 0)
			_pose[&"fore_r"] = Vector3(lerpf(0.9, 0.05, strike), 0, 0)
			_pose[&"arm_l"] = Vector3(lerpf(2.6, 0.5, strike), -0.3, 0)
			_pose[&"fore_l"] = Vector3(0.7, 0, 0)
			_pose[&"spine"] = Vector3(lerpf(0.32, -0.62, strike), 0, 0)
			_drop = lerpf(0.0, 0.16, strike)
		_:
			var side: float = 1.0 if move.style == AttackMove.Style.SLASH_RIGHT else -1.0
			_pose[&"arm_r"] = Vector3(1.38, lerpf(-1.25, 1.0, strike) * side, 0)
			_pose[&"fore_r"] = Vector3(lerpf(0.8, 0.05, strike), 0, 0)
			_pose[&"arm_l"] = Vector3(0.5, 0, -0.55)
			_pose[&"spine"] = Vector3(-0.2, lerpf(-0.75, 0.7, strike) * side, 0)
			_pose[&"hips"].y = lerpf(-0.3, 0.25, strike) * side
			_drop = 0.1
	_pose[&"leg_l"] = Vector3(lerpf(0.1, 0.6, strike), 0, -0.08)
	_pose[&"shin_l"].x = lerpf(-0.3, -0.6, strike)
	_pose[&"leg_r"] = Vector3(lerpf(-0.1, -0.5, strike), 0, 0.08)
	_apply(delta, move.is_active(time))


func animate_roll(delta: float, progress: float) -> void:
	_target_idle()
	_stiffness = 26.0
	var tuck: float = sin(progress * PI)
	for suffix: String in ["l", "r"]:
		_pose[StringName("leg_" + suffix)] = Vector3(1.9 * tuck, 0, 0)
		_pose[StringName("shin_" + suffix)] = Vector3(-2.1 * tuck, 0, 0)
		_pose[StringName("arm_" + suffix)] = Vector3(1.3 * tuck, 0, 0)
	_pose[&"spine"] = Vector3(-0.9 * tuck, 0, 0)
	_pose[&"head"] = Vector3(-0.5 * tuck, 0, 0)
	_drop = 0.5 * tuck
	_apply(delta)
	_pivot.rotation.x = -TAU * smoothstep(0.0, 1.0, progress)
	_lift_above_floor()


## Raises the whole body when the turning head or knees would sink into the floor.
func _lift_above_floor() -> void:
	var lowest: float = INF
	for point: Array in ROLL_POINTS:
		var joint: Node3D = joints[point[0]]
		lowest = minf(lowest, to_local(joint.to_global(point[1])).y - float(point[2]))
	_pivot.position.y += maxf(-lowest, 0.0)


func animate_drink(delta: float) -> void:
	_target_idle()
	_stiffness = 10.0
	_pose[&"arm_l"] = Vector3(1.5, 0.5, 0)
	_pose[&"fore_l"] = Vector3(1.9, 0, 0)
	_pose[&"head"] = Vector3(0.45, 0, 0)
	_apply(delta)


func animate_stagger(delta: float) -> void:
	_target_idle()
	_stiffness = 20.0
	_pose[&"spine"] = Vector3(0.5, 0.35, 0)
	_pose[&"head"] = Vector3(0.4, 0, 0.2)
	_pose[&"arm_l"] = Vector3(0.7, 0, -0.9)
	_pose[&"arm_r"] = Vector3(0.3, 0, 0.9)
	_apply(delta)


func animate_death(delta: float, time: float) -> void:
	_target_idle()
	_stiffness = 6.0
	_pose[&"spine"] = Vector3(-0.7, 0.2, 0.1)
	_pose[&"head"] = Vector3(-0.6, 0.2, 0)
	_pose[&"leg_l"] = Vector3(0.5, 0, 0)
	_pose[&"leg_r"] = Vector3(0.2, 0, 0.1)
	_pose[&"shin_l"] = Vector3(-1.6, 0, 0)
	_pose[&"shin_r"] = Vector3(-1.7, 0, 0)
	_pose[&"arm_r"] = Vector3(0.2, 0, 0.4)
	_drop = 0.42
	_apply(delta)
	var fall: float = smoothstep(0.45, 1.1, time)
	_pivot.rotation.x = -1.25 * fall
	_pivot.position.y = lerpf(0.95, 0.68, fall)


func _target_idle() -> void:
	var breath: float = sin(_clock * 1.8) * 0.025
	_drop = 0.03 + breath * 0.3
	_pose[&"hips"] = Vector3.ZERO
	_pose[&"spine"] = Vector3(-0.1 + breath, -0.12, 0)
	_pose[&"head"] = Vector3(0.06 - breath, 0.12, 0)
	_pose[&"arm_l"] = Vector3(0.2, 0, -0.16)
	_pose[&"arm_r"] = Vector3(0.3, 0, 0.16)
	_pose[&"fore_l"] = Vector3(0.45, 0, 0)
	_pose[&"fore_r"] = Vector3(0.55, 0, 0)
	_pose[&"leg_l"] = Vector3(0.16, 0, -0.05)
	_pose[&"leg_r"] = Vector3(-0.06, 0, 0.05)
	_pose[&"shin_l"] = Vector3(-0.22, 0, 0)
	_pose[&"shin_r"] = Vector3(-0.2, 0, 0)


func _apply(delta: float, trail_active: bool = false) -> void:
	_clock += delta
	var blend: float = 1.0 - exp(-_stiffness * delta)
	for joint: StringName in JOINTS:
		joints[joint].rotation = joints[joint].rotation.lerp(_pose[joint], blend)
	_pivot.rotation.x = 0.0
	_pivot.position.y = lerpf(_pivot.position.y, 0.95 - _drop, blend)
	_update_trail(trail_active)
	_flash = maxf(_flash - delta * 6.0, 0.0)
	_flash_material.albedo_color = Color(1.0, 0.55, 0.35, _flash * 0.7)


func _joint(joint: StringName, parent: Node3D, offset: Vector3) -> void:
	var node: Node3D = Node3D.new()
	node.name = joint
	node.position = offset
	parent.add_child(node)
	joints[joint] = node


func _attach(part: PixelBatch, joint: StringName, roughness: float, metallic: float) -> void:
	var mesh: MeshInstance3D = part.build(roughness, metallic)
	mesh.material_overlay = _flash_material
	joints[joint].add_child(mesh)


func _add_cape(color: Color) -> void:
	var cape: PixelBatch = _part(12)
	for i: int in 4:
		cape.box(Vector3(0.42 + i * 0.03, 0.25, 0.035), Transform3D(Basis(Vector3.RIGHT, -0.1 - i * 0.05), Vector3(0, 0.42 - i * 0.23, 0.19 + i * 0.045)), color)
	_attach(cape, &"spine", 0.95, 0.0)


func _add_weapon(size: float, is_player: bool) -> void:
	var holder: Node3D = Node3D.new()
	holder.position = Vector3(0, -0.3, 0)
	holder.rotation.x = -0.55
	holder.scale = Vector3.ONE * size
	joints[&"fore_r"].add_child(holder)
	var steel: Color = Color("aeb6c2") if is_player else Color("6b5a4a")
	var along: Basis = Basis(Vector3.RIGHT, -PI / 2.0)
	var blade: PixelBatch = _part(20)
	blade.box(Vector3(0.1, 0.84, 0.035), Transform3D(along, Vector3(0, 0, -0.6)), steel)
	blade.box(Vector3(0.035, 0.8, 0.045), Transform3D(along, Vector3(0, 0, -0.56)), steel.darkened(0.3))
	blade.box(Vector3(0.065, 0.07, 0.035), Transform3D(along, Vector3(0, 0, -1.055)), steel)
	blade.box(Vector3(0.033, 0.07, 0.035), Transform3D(along, Vector3(0, 0, -1.12)), steel.lightened(0.15))
	blade.box(Vector3(0.32, 0.07, 0.07), _at(0, 0, -0.15), GOLD if is_player else RUST)
	blade.box(Vector3(0.05, 0.24, 0.05), Transform3D(along, Vector3.ZERO), LEATHER)
	blade.box(Vector3(0.085, 0.085, 0.085), _at(0, 0, 0.14), GOLD if is_player else RUST)
	holder.add_child(blade.build(0.3, 0.35))
	blade_base = Node3D.new()
	blade_base.position.z = -0.35
	holder.add_child(blade_base)
	blade_tip = Node3D.new()
	blade_tip.position.z = -1.18
	holder.add_child(blade_tip)


func _add_trail() -> void:
	_trail_node = MeshInstance3D.new()
	_trail_node.mesh = _trail
	_trail_node.top_level = true
	_trail_node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_trail_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	_trail_node.material_override = material
	add_child(_trail_node)


func _update_trail(active: bool) -> void:
	if active:
		_trail_points.append(PackedVector3Array([blade_base.global_position, blade_tip.global_position]))
	if _trail_points.size() > TRAIL_POINTS or (not active and not _trail_points.is_empty()):
		_trail_points.pop_front()
	_trail.clear_surfaces()
	if _trail_points.size() < 2:
		return
	_trail_node.global_transform = Transform3D.IDENTITY
	_trail.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i: int in _trail_points.size():
		var alpha: float = float(i) / _trail_points.size() * 0.45
		_trail.surface_set_color(Color(_trail_color, alpha * 0.2))
		_trail.surface_add_vertex(_trail_points[i][0])
		_trail.surface_set_color(Color(_trail_color, alpha))
		_trail.surface_add_vertex(_trail_points[i][1])
	_trail.surface_end()


func _part(random_seed: int) -> PixelBatch:
	return PixelBatch.new(random_seed, PixelBatch.CHARACTER_DENSITY)


func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))

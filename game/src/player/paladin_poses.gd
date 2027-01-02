class_name PaladinPoses
extends RefCounted
## The key poses of the paladin with sword and shield, see BlockFigure. The sword points along the
## forearm at sword.x = -90 and forward at 0. Every attack has to look different from its first moment.

const STAND: Dictionary[StringName, Vector3] = {
	&"shift": Vector3(0, 0.03, 0), &"torso": Vector3(-4, -8, 0), &"head": Vector3(2, 8, 0),
	&"arm_right": Vector3(8, 0, 10), &"forearm_right": Vector3(42, 0, 0), &"sword": Vector3(-35, 0, 0),
	&"arm_left": Vector3(14, 0, -10), &"forearm_left": Vector3(55, -25, 0),
	&"leg_right": Vector3(-10, 0, 5), &"shin_right": Vector3(-10, 0, 0),
	&"leg_left": Vector3(14, 0, -5), &"shin_left": Vector3(-14, 0, 0),
}
const BLOCK: Dictionary[StringName, Vector3] = {
	&"shift": Vector3(0, 0, 0), &"torso": Vector3(-8, -18, 0), &"head": Vector3(0, 18, 0),
	&"arm_right": Vector3(-12, 0, 14), &"forearm_right": Vector3(70, 0, 0), &"sword": Vector3(-40, 0, 0),
	&"arm_left": Vector3(28, 0, -6), &"forearm_left": Vector3(82, -72, 0), &"shield": Vector3(0, 0, 10),
	&"leg_right": Vector3(-20, 0, 6), &"shin_right": Vector3(-20, 0, 0),
	&"leg_left": Vector3(28, 0, -6), &"shin_left": Vector3(-30, 0, 0),
}
const HURT: Dictionary[StringName, Vector3] = {
	&"shift": Vector3(0, 0.04, 0.1), &"torso": Vector3(24, 14, 6), &"head": Vector3(18, 0, 8),
	&"arm_right": Vector3(25, 0, 40), &"forearm_right": Vector3(35, 0, 0), &"sword": Vector3(-20, 0, 0),
	&"arm_left": Vector3(20, 0, -45), &"forearm_left": Vector3(30, 0, 0),
	&"leg_right": Vector3(-26, 0, 6), &"shin_right": Vector3(-20, 0, 0),
	&"leg_left": Vector3(8, 0, -6), &"shin_left": Vector3(-30, 0, 0),
}
const DEAD: Dictionary[StringName, Vector3] = {
	&"shift": Vector3(0, -0.64, 0.2), &"hips": Vector3(86, 0, 0), &"head": Vector3(-8, 30, 0),
	&"arm_right": Vector3(0, 0, 62), &"forearm_right": Vector3(10, 0, 0), &"sword": Vector3(-88, 0, 0),
	&"arm_left": Vector3(0, 0, -50), &"forearm_left": Vector3(12, 0, 0),
	&"leg_right": Vector3(4, 0, 10), &"leg_left": Vector3(16, 0, -8), &"shin_left": Vector3(-26, 0, 0),
}
const TUCK: Dictionary[StringName, Vector3] = {
	&"shift": Vector3(0, -0.36, 0), &"torso": Vector3(-50, 0, 0), &"head": Vector3(-55, 0, 0),
	&"arm_right": Vector3(30, 0, 8), &"forearm_right": Vector3(70, 0, 0), &"sword": Vector3(-60, 0, 0),
	&"arm_left": Vector3(30, 0, -8), &"forearm_left": Vector3(70, -30, 0),
	&"leg_right": Vector3(95, 0, 4), &"shin_right": Vector3(-120, 0, 0),
	&"leg_left": Vector3(105, 0, -4), &"shin_left": Vector3(-120, 0, 0),
}
## The pose at the end of the windup and at the end of the active part of every action.
const ACTIONS: Dictionary[StringName, Array] = {
	# From the right to the left.
	&"light": [{
		&"shift": Vector3(0, 0, 0), &"torso": Vector3(-4, -48, 0), &"head": Vector3(0, 40, 0),
		&"arm_right": Vector3(82, -62, 0), &"forearm_right": Vector3(28, 0, 0), &"sword": Vector3(-55, 0, 0),
		&"arm_left": Vector3(35, 0, -12), &"forearm_left": Vector3(70, -30, 0),
		&"leg_right": Vector3(-24, 0, 5), &"shin_right": Vector3(-12, 0, 0),
		&"leg_left": Vector3(24, 0, -5), &"shin_left": Vector3(-20, 0, 0),
	}, {
		&"shift": Vector3(0, -0.05, -0.08), &"torso": Vector3(-14, 40, 0), &"head": Vector3(4, -34, 0),
		&"arm_right": Vector3(72, 42, 0), &"forearm_right": Vector3(6, 0, 0), &"sword": Vector3(-82, 0, 0),
		&"arm_left": Vector3(-20, 0, -25), &"forearm_left": Vector3(50, 0, 0),
		&"leg_right": Vector3(-34, 0, 5), &"shin_right": Vector3(-8, 0, 0),
		&"leg_left": Vector3(36, 0, -5), &"shin_left": Vector3(-36, 0, 0),
	}],
	# Back from the left to the right.
	&"light_2": [{
		&"shift": Vector3(0, 0, 0), &"torso": Vector3(-8, 52, 0), &"head": Vector3(0, -44, 0),
		&"arm_right": Vector3(78, 62, 0), &"forearm_right": Vector3(50, 0, 0), &"sword": Vector3(-50, 0, 0),
		&"arm_left": Vector3(-25, 0, -25), &"forearm_left": Vector3(55, 0, 0),
		&"leg_right": Vector3(22, 0, 5), &"shin_right": Vector3(-20, 0, 0),
		&"leg_left": Vector3(-24, 0, -5), &"shin_left": Vector3(-12, 0, 0),
	}, {
		&"shift": Vector3(0, -0.05, -0.08), &"torso": Vector3(-12, -44, 0), &"head": Vector3(4, 38, 0),
		&"arm_right": Vector3(76, -46, 0), &"forearm_right": Vector3(6, 0, 0), &"sword": Vector3(-82, 0, 0),
		&"arm_left": Vector3(40, 0, -10), &"forearm_left": Vector3(70, -40, 0),
		&"leg_right": Vector3(36, 0, 5), &"shin_right": Vector3(-36, 0, 0),
		&"leg_left": Vector3(-34, 0, -5), &"shin_left": Vector3(-8, 0, 0),
	}],
	# Diagonally down from above the right shoulder.
	&"light_3": [{
		&"shift": Vector3(0, -0.01, 0.04), &"torso": Vector3(10, -38, -6), &"head": Vector3(-4, 32, 0),
		&"arm_right": Vector3(148, -34, 0), &"forearm_right": Vector3(48, 0, 0), &"sword": Vector3(-40, 0, 0),
		&"arm_left": Vector3(60, 0, -15), &"forearm_left": Vector3(40, -20, 0),
		&"leg_right": Vector3(-28, 0, 6), &"shin_right": Vector3(-6, 0, 0),
		&"leg_left": Vector3(30, 0, -6), &"shin_left": Vector3(-34, 0, 0),
	}, {
		&"shift": Vector3(0, -0.11, -0.12), &"torso": Vector3(-28, 48, 0), &"head": Vector3(14, -40, 0),
		&"arm_right": Vector3(48, 30, 0), &"forearm_right": Vector3(4, 0, 0), &"sword": Vector3(-80, 0, 0),
		&"arm_left": Vector3(-35, 0, -30), &"forearm_left": Vector3(40, 0, 0),
		&"leg_right": Vector3(-42, 0, 6), &"shin_right": Vector3(-10, 0, 0),
		&"leg_left": Vector3(48, 0, -6), &"shin_left": Vector3(-52, 0, 0),
	}],
	# With both hands from far behind the head down to the ground.
	&"heavy": [{
		&"shift": Vector3(0, -0.01, 0.1), &"torso": Vector3(22, 0, 0), &"head": Vector3(-18, 0, 0),
		&"arm_right": Vector3(172, 14, 0), &"forearm_right": Vector3(62, 0, 0), &"sword": Vector3(-70, 0, 0),
		&"arm_left": Vector3(165, -14, 0), &"forearm_left": Vector3(60, 0, 0),
		&"leg_right": Vector3(-30, 0, 8), &"shin_right": Vector3(-14, 0, 0),
		&"leg_left": Vector3(22, 0, -8), &"shin_left": Vector3(-30, 0, 0),
	}, {
		&"shift": Vector3(0, -0.21, -0.16), &"torso": Vector3(-46, 0, 0), &"head": Vector3(30, 0, 0),
		&"arm_right": Vector3(66, 14, 0), &"forearm_right": Vector3(6, 0, 0), &"sword": Vector3(-64, 0, 0),
		&"arm_left": Vector3(62, -14, 0), &"forearm_left": Vector3(12, 0, 0),
		&"leg_right": Vector3(-44, 0, 8), &"shin_right": Vector3(-26, 0, 0),
		&"leg_left": Vector3(62, 0, -8), &"shin_left": Vector3(-68, 0, 0),
	}],
	# A straight thrust.
	&"riposte": [{
		&"shift": Vector3(0, -0.02, 0.12), &"torso": Vector3(-6, -56, 0), &"head": Vector3(0, 50, 0),
		&"arm_right": Vector3(-42, 50, 0), &"forearm_right": Vector3(100, 0, 0), &"sword": Vector3(-58, 0, 0),
		&"arm_left": Vector3(75, 30, 0), &"forearm_left": Vector3(20, 0, 0),
		&"leg_right": Vector3(-34, 0, 6), &"shin_right": Vector3(-30, 0, 0),
		&"leg_left": Vector3(26, 0, -6), &"shin_left": Vector3(-34, 0, 0),
	}, {
		&"shift": Vector3(0, -0.17, -0.24), &"torso": Vector3(-20, 28, 0), &"head": Vector3(14, -24, 0),
		&"arm_right": Vector3(98, -24, 0), &"forearm_right": Vector3(4, 0, 0), &"sword": Vector3(-84, 0, 0),
		&"arm_left": Vector3(-45, 0, -25), &"forearm_left": Vector3(30, 0, 0),
		&"leg_right": Vector3(-52, 0, 6), &"shin_right": Vector3(-6, 0, 0),
		&"leg_left": Vector3(54, 0, -6), &"shin_left": Vector3(-56, 0, 0),
	}],
	# The shield sweeps from the right to the left.
	&"parry": [{
		&"shift": Vector3(0, 0.02, 0), &"torso": Vector3(-6, -34, 0), &"head": Vector3(0, 30, 0),
		&"arm_right": Vector3(-20, 0, 18), &"forearm_right": Vector3(60, 0, 0), &"sword": Vector3(-40, 0, 0),
		&"arm_left": Vector3(66, -46, 0), &"forearm_left": Vector3(40, -40, 0),
		&"leg_right": Vector3(-18, 0, 5), &"shin_right": Vector3(-14, 0, 0),
		&"leg_left": Vector3(24, 0, -5), &"shin_left": Vector3(-24, 0, 0),
	}, {
		&"shift": Vector3(0, 0, -0.06), &"torso": Vector3(-4, 38, 0), &"head": Vector3(0, -32, 0),
		&"arm_right": Vector3(-30, 0, 24), &"forearm_right": Vector3(70, 0, 0), &"sword": Vector3(-50, 0, 0),
		&"arm_left": Vector3(92, 36, 0), &"forearm_left": Vector3(14, 0, 0), &"shield": Vector3(0, -115, 0),
		&"leg_right": Vector3(-24, 0, 5), &"shin_right": Vector3(-10, 0, 0),
		&"leg_left": Vector3(32, 0, -5), &"shin_left": Vector3(-32, 0, 0),
	}],
}


static func windup(action: StringName) -> Dictionary[StringName, Vector3]:
	return _typed(ACTIONS[action][0])


static func strike(action: StringName) -> Dictionary[StringName, Vector3]:
	return _typed(ACTIONS[action][1])


## Nested constants lose their type.
static func _typed(pose: Dictionary) -> Dictionary[StringName, Vector3]:
	return Dictionary(pose, TYPE_STRING_NAME, &"", null, TYPE_VECTOR3, &"", null)

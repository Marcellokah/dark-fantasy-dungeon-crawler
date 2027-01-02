class_name SkeletonPoses
extends RefCounted
## The key poses of the skeleton with a sword, see BlockFigure. The sword points along the forearm at
## sword.x = -90 and forward at 0. Every attack has to look different from its first moment.

## Hunched, the blade hangs beside the leg.
const STAND: Dictionary[StringName, Vector3] = {
	&"shift": Vector3(0, 0.02, 0), &"torso": Vector3(-14, -6, 0), &"head": Vector3(8, 6, 5),
	&"arm_right": Vector3(6, 0, 12), &"forearm_right": Vector3(28, 0, 0), &"sword": Vector3(-42, 0, 0),
	&"arm_left": Vector3(18, 0, -10), &"forearm_left": Vector3(30, 0, 0),
	&"leg_right": Vector3(-8, 0, 4), &"shin_right": Vector3(-14, 0, 0),
	&"leg_left": Vector3(18, 0, -4), &"shin_left": Vector3(-24, 0, 0),
}
const HURT: Dictionary[StringName, Vector3] = {
	&"shift": Vector3(0, 0.02, 0.12), &"torso": Vector3(30, -20, -8), &"head": Vector3(24, 0, -14),
	&"arm_right": Vector3(20, 0, 62), &"forearm_right": Vector3(20, 0, 0), &"sword": Vector3(-20, 0, 0),
	&"arm_left": Vector3(40, 0, -58), &"forearm_left": Vector3(20, 0, 0),
	&"leg_right": Vector3(-28, 0, 6), &"shin_right": Vector3(-16, 0, 0),
	&"leg_left": Vector3(10, 0, -6), &"shin_left": Vector3(-26, 0, 0),
}
## After a parry: on one knee, the sword arm flung aside, open for the riposte.
const DEFENCELESS: Dictionary[StringName, Vector3] = {
	&"shift": Vector3(0, -0.28, 0.05), &"torso": Vector3(-30, 24, 0), &"head": Vector3(-22, 0, 10),
	&"arm_right": Vector3(-20, 0, 62), &"forearm_right": Vector3(12, 0, 0), &"sword": Vector3(-88, 0, 0),
	&"arm_left": Vector3(36, 0, -6), &"forearm_left": Vector3(20, 0, 0),
	&"leg_right": Vector3(-4, 0, 4), &"shin_right": Vector3(-92, 0, 0),
	&"leg_left": Vector3(84, 0, -8), &"shin_left": Vector3(-84, 0, 0),
}
## Face down like a dropped puppet: every part lies flat on the ground, one knee drawn up to the side.
const DEAD: Dictionary[StringName, Vector3] = {
	&"shift": Vector3(0, -0.725, -0.1), &"hips": Vector3(-85, 0, 0), &"torso": Vector3(-5, 4, 9), &"head": Vector3(0, 88, 5),
	&"arm_right": Vector3(7, 12, 118), &"forearm_right": Vector3(-7, 12, 22), &"sword": Vector3(-91, -1, 89),
	&"arm_left": Vector3(25, -1, -42), &"forearm_left": Vector3(6, 0, -48),
	&"leg_right": Vector3(28, -87, -2), &"shin_right": Vector3(-58, 0, 6),
	&"leg_left": Vector3(8, 86, 2), &"shin_left": Vector3(-22, 0, -7),
}
## The pose at the end of the windup and at the end of the active part of every strike.
const STRIKES: Dictionary[StringName, Array] = {
	# The blade goes far out to the right and sweeps to the left.
	&"quick_slash": [{
		&"shift": Vector3(0, -0.02, 0.02), &"torso": Vector3(-6, -52, 0), &"head": Vector3(0, 46, 0),
		&"arm_right": Vector3(78, -66, 0), &"forearm_right": Vector3(24, 0, 0), &"sword": Vector3(-60, 0, 0),
		&"arm_left": Vector3(40, 0, -14), &"forearm_left": Vector3(40, 0, 0),
		&"leg_right": Vector3(-26, 0, 5), &"shin_right": Vector3(-12, 0, 0),
		&"leg_left": Vector3(26, 0, -5), &"shin_left": Vector3(-24, 0, 0),
	}, {
		&"shift": Vector3(0, -0.06, -0.12), &"torso": Vector3(-18, 46, 0), &"head": Vector3(8, -40, 0),
		&"arm_right": Vector3(74, 40, 0), &"forearm_right": Vector3(4, 0, 0), &"sword": Vector3(-84, 0, 0),
		&"arm_left": Vector3(-28, 0, -24), &"forearm_left": Vector3(30, 0, 0),
		&"leg_right": Vector3(-36, 0, 5), &"shin_right": Vector3(-8, 0, 0),
		&"leg_left": Vector3(38, 0, -5), &"shin_left": Vector3(-38, 0, 0),
	}],
	# Coiled to the left, the blade low behind the hip, then up and out to the right.
	&"double_first": [{
		&"shift": Vector3(0, -0.07, 0), &"torso": Vector3(-26, 58, 0), &"head": Vector3(14, -50, 0),
		&"arm_right": Vector3(46, 74, 0), &"forearm_right": Vector3(34, 0, 0), &"sword": Vector3(-72, 0, 0),
		&"arm_left": Vector3(-30, 0, -20), &"forearm_left": Vector3(30, 0, 0),
		&"leg_right": Vector3(36, 0, 5), &"shin_right": Vector3(-46, 0, 0),
		&"leg_left": Vector3(-26, 0, -5), &"shin_left": Vector3(-28, 0, 0),
	}, {
		&"shift": Vector3(0, -0.06, -0.1), &"torso": Vector3(-8, -42, 0), &"head": Vector3(0, 38, 0),
		&"arm_right": Vector3(88, -44, 0), &"forearm_right": Vector3(4, 0, 0), &"sword": Vector3(-84, 0, 0),
		&"arm_left": Vector3(34, 0, -24), &"forearm_left": Vector3(40, 0, 0),
		&"leg_right": Vector3(38, 0, 5), &"shin_right": Vector3(-38, 0, 0),
		&"leg_left": Vector3(-36, 0, -5), &"shin_left": Vector3(-8, 0, 0),
	}],
	# From there over the right shoulder and down across the body.
	&"double_second": [{
		&"shift": Vector3(0, 0, 0), &"torso": Vector3(6, -40, -8), &"head": Vector3(0, 34, 0),
		&"arm_right": Vector3(140, -30, 0), &"forearm_right": Vector3(40, 0, 0), &"sword": Vector3(-50, 0, 0),
		&"arm_left": Vector3(50, 0, -20), &"forearm_left": Vector3(40, 0, 0),
		&"leg_right": Vector3(24, 0, 5), &"shin_right": Vector3(-24, 0, 0),
		&"leg_left": Vector3(-24, 0, -5), &"shin_left": Vector3(-10, 0, 0),
	}, {
		&"shift": Vector3(0, -0.1, -0.12), &"torso": Vector3(-24, 44, 0), &"head": Vector3(12, -38, 0),
		&"arm_right": Vector3(62, 36, 0), &"forearm_right": Vector3(4, 0, 0), &"sword": Vector3(-76, 0, 0),
		&"arm_left": Vector3(-30, 0, -26), &"forearm_left": Vector3(30, 0, 0),
		&"leg_right": Vector3(-42, 0, 5), &"shin_right": Vector3(-10, 0, 0),
		&"leg_left": Vector3(44, 0, -5), &"shin_left": Vector3(-46, 0, 0),
	}],
	# Both arms high, the blade upright behind the head: a long threat, then straight down.
	&"delayed_heavy": [{
		&"shift": Vector3(0, 0.02, 0.1), &"torso": Vector3(20, -6, 0), &"head": Vector3(-10, 4, 0),
		&"arm_right": Vector3(172, 14, 0), &"forearm_right": Vector3(34, 0, 0), &"sword": Vector3(-46, 0, 0),
		&"arm_left": Vector3(168, -18, 0), &"forearm_left": Vector3(40, 0, 0),
		&"leg_right": Vector3(-24, 0, 6), &"shin_right": Vector3(-8, 0, 0),
		&"leg_left": Vector3(20, 0, -6), &"shin_left": Vector3(-18, 0, 0),
	}, {
		&"shift": Vector3(0, -0.16, -0.16), &"torso": Vector3(-44, 4, 0), &"head": Vector3(26, 0, 0),
		&"arm_right": Vector3(74, 12, 0), &"forearm_right": Vector3(6, 0, 0), &"sword": Vector3(-46, 0, 0),
		&"arm_left": Vector3(76, -16, 0), &"forearm_left": Vector3(10, 0, 0),
		&"leg_right": Vector3(-44, 0, 6), &"shin_right": Vector3(-18, 0, 0),
		&"leg_left": Vector3(54, 0, -6), &"shin_left": Vector3(-60, 0, 0),
	}],
}


static func windup(id: StringName) -> Dictionary[StringName, Vector3]:
	return _typed(STRIKES[id][0])


static func strike(id: StringName) -> Dictionary[StringName, Vector3]:
	return _typed(STRIKES[id][1])


static func _typed(pose: Dictionary) -> Dictionary[StringName, Vector3]:
	return Dictionary(pose, TYPE_STRING_NAME, &"", null, TYPE_VECTOR3, &"", null)

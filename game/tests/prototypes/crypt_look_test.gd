extends GdUnitTestSuite
## Geometry and font checks that screenshots can miss.

const STEP: float = 1.0 / 60.0
const HUNGARIAN: String = "áéíóöőúüűÁÉÍÓÖŐÚÜŰ·:?!0123456789"


func _rig(is_player: bool, bulky: bool = false) -> FighterRig:
	var rig: FighterRig = auto_free(FighterRig.new())
	add_child(rig)
	rig.build(is_player, bulky)
	return rig


func _lowest_body_point(rig: FighterRig) -> float:
	var lowest: float = INF
	for joint: StringName in FighterRig.JOINTS:
		# The first mesh is the body part itself; the cape may touch the floor.
		for child: Node in rig.joints[joint].get_children():
			if child is MeshInstance3D:
				var mesh: MeshInstance3D = child
				var box: AABB = mesh.get_aabb()
				for corner: int in 8:
					lowest = minf(lowest, rig.to_local(mesh.to_global(box.get_endpoint(corner))).y)
				break
	return lowest


func test_roll_keeps_the_body_above_the_floor() -> void:
	var rig: FighterRig = _rig(true)
	for i: int in 30:
		rig.animate_move(STEP, 0.0, Vector3.ZERO)
	var lowest: float = INF
	for i: int in 37:
		rig.animate_roll(STEP, i / 36.0)
		lowest = minf(lowest, _lowest_body_point(rig))
	assert_float(lowest).is_greater(-0.15)


func test_torso_reaches_into_the_pelvis() -> void:
	for rig: FighterRig in [_rig(true), _rig(false), _rig(false, true)]:
		var hips: MeshInstance3D = rig.joints[&"hips"].find_children("*", "MeshInstance3D", false, false)[0]
		var torso: MeshInstance3D = rig.joints[&"spine"].find_children("*", "MeshInstance3D", false, false)[0]
		var torso_bottom: float = rig.joints[&"spine"].position.y + torso.get_aabb().position.y
		assert_float(torso_bottom).is_less(hips.get_aabb().end.y - 0.05)


func test_fonts_have_every_hungarian_letter() -> void:
	for font: FontFile in [CryptHud.TITLE_FONT, CryptHud.TEXT_FONT]:
		for letter: String in HUNGARIAN:
			assert_bool(font.has_char(letter.unicode_at(0))).override_failure_message("%s: %s" % [font.get_font_name(), letter]).is_true()

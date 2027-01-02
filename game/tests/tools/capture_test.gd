extends GdUnitTestSuite
## The parts of the screenshot tool that need no display.

const Capture: GDScript = preload("res://tools/capture.gd")


func _scene() -> Node3D:
	var scene: Node3D = auto_free(Node3D.new())
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.name = "Lamp"
	scene.add_child(lamp)
	var label: Label3D = Label3D.new()
	label.name = "Text"
	lamp.add_child(label)
	return scene


func test_values_reach_the_node() -> void:
	var scene: Node3D = _scene()
	for setting: String in ["Lamp:light_energy=3", "Lamp:position=Vector3(1, -2, 0.1)", "Lamp:shadow_enabled=true", "Lamp/Text:text=a = b: c", "Lamp/Text:text=12", ".:rotation:y=0.7"]:
		assert_str(Capture.apply_setting(scene, setting)).is_empty()
		assert_bool(Capture.still_set(scene, setting)).is_true()
	var lamp: OmniLight3D = scene.get_node("Lamp")
	assert_float(lamp.light_energy).is_equal(3.0)
	assert_vector(lamp.position).is_equal_approx(Vector3(1, -2, 0.1), Vector3.ONE * 0.0001)
	assert_bool(lamp.shadow_enabled).is_true()
	assert_str((lamp.get_node("Text") as Label3D).text).is_equal("12")
	assert_float(scene.rotation.y).is_equal_approx(0.7, 0.0001)


func test_a_wrong_setting_is_named() -> void:
	var scene: Node3D = _scene()
	assert_str(Capture.apply_setting(scene, "Lmp:light_energy=3")).contains("No node Lmp")
	assert_str(Capture.apply_setting(scene, "Lamp:energy=3")).contains("no property energy")
	assert_str(Capture.apply_setting(scene, "Lamp:position=3")).contains("did not accept")
	assert_str(Capture.apply_setting(scene, "Lamp:light_energy=Vector3(1, 2, 3)")).contains("did not accept")


func test_an_overwritten_setting_is_noticed() -> void:
	var scene: Node3D = _scene()
	Capture.apply_setting(scene, "Lamp:light_energy=3")
	(scene.get_node("Lamp") as OmniLight3D).light_energy = 1.0
	assert_bool(Capture.still_set(scene, "Lamp:light_energy=3")).is_false()
	scene.get_node("Lamp").free()
	assert_bool(Capture.still_set(scene, "Lamp:light_energy=3")).is_false()


func test_the_view_keeps_the_lens_and_looks_at_the_point() -> void:
	var own: Camera3D = auto_free(Camera3D.new())
	own.fov = 42.0
	own.far = 900.0
	for to: Vector3 in [Vector3(4, 2, -3), Vector3(1, -9, 2), Vector3(1, 30, 2)]:
		var from: Vector3 = Vector3(1, 2, 2)
		var camera: Camera3D = auto_free(Capture.view_from(own, from, to))
		assert_float(camera.fov).is_equal(42.0)
		assert_float(camera.far).is_equal(900.0)
		assert_vector(camera.position).is_equal(from)
		assert_vector(-camera.basis.z).is_equal_approx(from.direction_to(to), Vector3.ONE * 0.001)
	assert_object(auto_free(Capture.view_from(null, Vector3.ZERO, Vector3.ONE))).is_not_null()


func test_point_is_read() -> void:
	assert_vector(Capture.to_point("1,-2.5,3")).is_equal(Vector3(1, -2.5, 3))

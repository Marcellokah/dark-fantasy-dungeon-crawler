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
	assert_str(Capture.apply_setting(scene, "Lamp:position:q=3")).contains("no property position:q")
	assert_str(Capture.apply_setting(scene, "Lamp:position:q=null")).contains("no property position:q")
	# A value that cannot be read must not pass as "nothing", not even where nothing was set before.
	for setting: String in ["Lamp:light_projector=res://nope.tres", "Lamp:light_projector=zzz", "Lamp:light_color=Color(1, 0.5, 0.2)", "Lamp:light_energy=abc",
			# Only the start of these can be read: a decimal comma, a typing mistake, something left over.
			"Lamp:light_energy=0,7", "Lamp:light_energy=0.7x", "Lamp:light_energy=5 junk", "Lamp:position=Vector3(1,0,0))) x", "Lamp:light_energy=0.7] x", "Lamp:light_energy= ", "Lamp:light_energy=5,\"x\""]:
		assert_str(Capture.apply_setting(scene, setting)).contains("Cannot read the value")
	assert_str(Capture.apply_setting(scene, "Lamp:light_projector=null")).is_empty()
	assert_str(Capture.apply_setting(scene, "Lamp:light_energy=Vector3(1, 2, 3)")).contains("did not accept")


func test_rounding_is_not_a_refusal() -> void:
	var scene: Node3D = _scene()
	add_child(scene)
	scene.rotation = Vector3(0.3, 1.1, -0.4)
	scene.position = Vector3(120, -7, 33)
	for angle: int in range(1, 180):
		assert_str(Capture.apply_setting(scene, "Lamp:rotation_degrees=Vector3(%d, 30, 0)" % -(angle / 2))).is_empty()
		assert_str(Capture.apply_setting(scene, "Lamp:rotation_degrees=Vector3(0, %d, 0)" % angle)).is_empty()
	assert_str(Capture.apply_setting(scene, "Lamp:global_position=Vector3(1, 2, 3)")).is_empty()
	assert_bool(Capture.still_set(scene, "Lamp:global_position=Vector3(1, 2, 3)")).is_true()
	assert_str(Capture.apply_setting(scene, "Lamp:global_basis=Basis(0, 0, 1, 0, 1, 0, -1, 0, 0)")).is_empty()
	assert_str(Capture.apply_setting(scene, "Lamp:global_transform=Transform3D(0, 0, 1, 0, 1, 0, -1, 0, 0, 7, 8, 9)")).is_empty()
	assert_str(Capture.apply_setting(scene, "Lamp:light_color=Color(1, 0.5, 0.2, 1)")).is_empty()


func test_a_setting_counts_when_the_scene_starts() -> void:
	var scene: Node3D = _scene()
	var late: Node3D = Node3D.new()
	late.name = "Late"
	var seen: Array[float] = []
	# Like a builder that reads its numbers once, and adds more nodes while it does.
	scene.ready.connect(func() -> void:
		seen.append((scene.get_node("Lamp") as OmniLight3D).light_energy)
		scene.add_child(late))
	assert_str(Capture.start(scene, self, ["Lamp:light_energy=3", "Late:position=Vector3(1, 2, 3)", "Lamp:global_position=Vector3(4, 5, 6)"])).is_empty()
	assert_array(seen).is_equal([3.0])
	assert_vector(late.position).is_equal(Vector3(1, 2, 3))
	assert_vector((scene.get_node("Lamp") as Node3D).global_position).is_equal_approx(Vector3(4, 5, 6), Vector3.ONE * 0.001)
	assert_str(Capture.start(_scene(), self, ["Lmp:light_energy=3"])).contains("No node Lmp")


func test_places_in_the_world_wait_for_the_start() -> void:
	assert_bool(Capture.sets_early("Lamp:global_position=Vector3(1, 2, 3)")).is_false()
	assert_bool(Capture.sets_early("Lamp:position=Vector3(1, 2, 3)")).is_true()


func test_an_overwritten_setting_is_noticed() -> void:
	var scene: Node3D = _scene()
	Capture.apply_setting(scene, "Lamp:light_energy=3")
	(scene.get_node("Lamp") as OmniLight3D).light_energy = 1.0
	assert_bool(Capture.still_set(scene, "Lamp:light_energy=3")).is_false()
	for pair: Array in [["position=Vector3(1, 2, 3)", "position", Vector3(1, 2, 3.01)], ["light_color=Color(1, 0.5, 0.2, 1)", "light_color", Color(1, 0.5, 0.21)], ["quaternion=Quaternion(0, 0.6, 0, 0.8)", "quaternion", Quaternion.IDENTITY]]:
		var setting: String = "Lamp:" + pair[0]
		assert_str(Capture.apply_setting(scene, setting)).is_empty()
		assert_bool(Capture.still_set(scene, setting)).is_true()
		scene.get_node("Lamp").set(pair[1], pair[2])
		assert_bool(Capture.still_set(scene, setting)).is_false()
	scene.get_node("Lamp").free()
	assert_bool(Capture.still_set(scene, "Lamp:light_energy=3")).is_false()


func test_the_view_keeps_the_lens_and_looks_at_the_point() -> void:
	var own: Camera3D = auto_free(Camera3D.new())
	own.fov = 42.0
	own.far = 900.0
	own.environment = Environment.new()
	own.attributes = CameraAttributesPractical.new()
	for to: Vector3 in [Vector3(4, 2, -3), Vector3(1, -9, 2), Vector3(1, 30, 2)]:
		var from: Vector3 = Vector3(1, 2, 2)
		var camera: Camera3D = auto_free(Capture.view_from(own, from, to))
		assert_float(camera.fov).is_equal(42.0)
		assert_float(camera.far).is_equal(900.0)
		assert_object(camera.environment).is_same(own.environment)
		assert_object(camera.attributes).is_same(own.attributes)
		assert_vector(camera.position).is_equal(from)
		assert_vector(-camera.basis.z).is_equal_approx(from.direction_to(to), Vector3.ONE * 0.001)
	# Straight down the top of the picture is the far side, not a random direction.
	assert_vector((auto_free(Capture.view_from(own, Vector3.UP, Vector3.ZERO)) as Camera3D).basis.y).is_equal_approx(Vector3.FORWARD, Vector3.ONE * 0.001)
	assert_object(auto_free(Capture.view_from(null, Vector3.ZERO, Vector3.ONE))).is_not_null()


func test_point_is_read() -> void:
	assert_vector(Capture.to_point("1,-2.5,3")).is_equal(Vector3(1, -2.5, 3))

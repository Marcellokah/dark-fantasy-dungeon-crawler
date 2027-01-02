extends SceneTree
## Renders a scene and saves a PNG. Needs a display, so it runs locally only.
## Use through: node tools/screenshot.mjs --scene res://scenes/main.tscn


func _initialize() -> void:
	_capture.call_deferred()


func _capture() -> void:
	var args: Dictionary[String, String] = {}
	var settings: PackedStringArray = []
	for arg: String in OS.get_cmdline_user_args():
		var pair: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
		if pair.size() != 2:
			continue
		if pair[0] == "set":
			settings.append(pair[1])
		else:
			args[pair[0]] = pair[1]
	var packed: PackedScene = load(args["scene"]) as PackedScene
	if packed == null:
		_fail("Cannot load scene %s" % args["scene"])
		return
	var scene: Node = packed.instantiate()
	var problem: String = start(scene, root, settings)
	if problem != "":
		_fail(problem)
		return
	var camera: Camera3D = null
	if args.has("camera"):
		camera = view_from(root.get_camera_3d(), to_point(args["camera"]), to_point(args["look-at"]))
		root.add_child(camera)
		camera.make_current()
	for i: int in int(args.get("frames", "60")):
		await process_frame
	if camera != null and root.get_camera_3d() != camera:
		_fail("The scene switched back to its own camera")
		return
	for setting: String in settings:
		if not still_set(scene, setting):
			print("NOTE the scene changed %s before the picture was taken" % setting)
	await RenderingServer.frame_post_draw
	var error: Error = root.get_texture().get_image().save_png(args["out"])
	# Sounds need a moment to let go of their files, otherwise quitting reports them as an error.
	scene.queue_free()
	await create_timer(0.15).timeout
	quit(0 if error == OK else 1)


func _fail(text: String) -> void:
	push_error(text)
	quit(1)


## Adds the scene with its settings. They are set twice: before the start for what the scene reads only once,
## and after it for nodes the scene makes itself. Returns what is wrong, or nothing.
static func start(scene: Node, parent: Node, settings: PackedStringArray) -> String:
	for setting: String in settings:
		if sets_early(setting):
			apply_setting(scene, setting)
	parent.add_child(scene)
	for setting: String in settings:
		var problem: String = apply_setting(scene, setting)
		if problem != "":
			return problem
	return ""


## A place in the world exists only inside the tree.
static func sets_early(setting: String) -> bool:
	return not _parts(setting)[1].begins_with("global_")


## Sets "<node>:<property>=<value>". Returns what is wrong, or nothing.
static func apply_setting(scene: Node, text: String) -> String:
	var parts: PackedStringArray = _parts(text)
	var node: Node = scene.get_node_or_null(parts[0])
	if node == null:
		return "No node %s in the scene" % parts[0]
	if not _has(node, parts[1]):
		return "%s has no property %s" % [parts[0], parts[1]]
	var value: Variant = _value(node, parts)
	if value == null and parts[2] != "null":
		return "Cannot read the value of %s" % text
	node.set_indexed(parts[1], value)
	if not _same(node.get_indexed(parts[1]), value):
		return "%s did not accept %s, it is %s" % [parts[0], text.get_slice("=", 0), node.get_indexed(parts[1])]
	return ""


## False when the scene itself wrote over the setting.
static func still_set(scene: Node, text: String) -> bool:
	var parts: PackedStringArray = _parts(text)
	var node: Node = scene.get_node_or_null(parts[0])
	return node != null and _same(node.get_indexed(parts[1]), _value(node, parts))


static func to_point(text: String) -> Vector3:
	var numbers: PackedFloat64Array = text.split_floats(",")
	return Vector3(numbers[0], numbers[1], numbers[2])


## A camera at from that looks at to, with the lens and the mood of the scene's own camera.
static func view_from(own: Camera3D, from: Vector3, to: Vector3) -> Camera3D:
	var camera: Camera3D = Camera3D.new()
	if own != null:
		for property: String in ["fov", "near", "far", "keep_aspect", "projection", "size", "cull_mask", "environment", "attributes"]:
			camera.set(property, own.get(property))
	# Straight up or down the usual "up" direction would not work.
	var up: Vector3 = Vector3.FORWARD if absf(from.direction_to(to).y) > 0.999 else Vector3.UP
	camera.look_at_from_position(from, to, up)
	return camera


## Node, property and value.
static func _parts(text: String) -> PackedStringArray:
	var node: String = text.get_slice(":", 0)
	var rest: PackedStringArray = text.substr(node.length() + 1).split("=", true, 1)
	return [node, rest[0], rest[1]]


## Every step of "position:y" has to exist.
static func _has(node: Node, path: String) -> bool:
	var at: Variant = node
	var so_far: String = ""
	for step: String in path.split(":"):
		so_far += (":" if so_far != "" else "") + step
		var next: Variant = node.get_indexed(so_far)
		if not (step in at if at is Object else next != null):
			return false
		at = next
	return true


static func _value(node: Node, parts: PackedStringArray) -> Variant:
	var now: Variant = node.get_indexed(parts[1])
	if now is String or now is StringName:
		return parts[2]
	# str_to_var drops what it cannot read at the end: "0,7" would be 0. In a list a second value or a leftover shows.
	var list: Variant = str_to_var("[%s, \"end\"]" % parts[2])
	return list[0] if list is Array and (list as Array).size() == 2 and list[1] is String else null


static func _same(a: Variant, b: Variant) -> bool:
	# An empty resource has the type of an object, a plain null does not.
	if a == null or b == null:
		return a == null and b == null
	var numbers: bool = (a is int or a is float) and (b is int or b is float)
	if numbers:
		# Parts of a vector are stored with less precision.
		return is_equal_approx(a, b)
	if (a is Vector2 and b is Vector2) or (a is Vector3 and b is Vector3) or (a is Vector4 and b is Vector4):
		# Turning degrees or world places into what is stored rounds them.
		return (a - b).length() <= 0.0001 * maxf(1.0, b.length())
	if (a is Quaternion and b is Quaternion) or (a is Basis and b is Basis) or (a is Transform3D and b is Transform3D):
		return a.is_equal_approx(b)
	var texts: bool = (a is String or a is StringName) and (b is String or b is StringName)
	return (texts or typeof(a) == typeof(b)) and a == b

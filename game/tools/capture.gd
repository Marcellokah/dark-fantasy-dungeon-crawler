extends SceneTree
## Renders a scene and saves a PNG. Needs a display, so it runs locally only.
## Use through: node tools/screenshot.mjs --scene res://scenes/main.tscn


func _initialize() -> void:
	_capture.call_deferred()


func _capture() -> void:
	var args: Dictionary[String, String] = {}
	for arg: String in OS.get_cmdline_user_args():
		var pair: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
		if pair.size() == 2:
			args[pair[0]] = pair[1]
	var packed: PackedScene = load(args["scene"]) as PackedScene
	if packed == null:
		push_error("Cannot load scene %s" % args["scene"])
		quit(1)
		return
	root.add_child(packed.instantiate())
	for i: int in int(args.get("frames", "60")):
		await process_frame
	await RenderingServer.frame_post_draw
	var error: Error = root.get_texture().get_image().save_png(args["out"])
	quit(0 if error == OK else 1)

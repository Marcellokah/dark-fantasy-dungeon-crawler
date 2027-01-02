extends SceneTree
## Measures loading and rendering time of scenes. Needs a display, so it runs locally only.
## Use through: node tools/perf.mjs --scene res://scenes/main.tscn


func _initialize() -> void:
	_measure.call_deferred()


func _measure() -> void:
	var args: Dictionary[String, String] = {}
	for arg: String in OS.get_cmdline_user_args():
		var pair: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
		if pair.size() == 2:
			args[pair[0]] = pair[1]
	var warm_up: int = int(args["warm-up"])
	var frames: int = int(args["frames"])
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var view: RID = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	print("DEVICE %s, %d x %d, screen %.0f Hz" % [RenderingServer.get_video_adapter_name(), root.size.x, root.size.y, DisplayServer.screen_get_refresh_rate()])
	for path: String in args["scenes"].split(","):
		var start: int = Time.get_ticks_msec()
		var packed: PackedScene = load(path) as PackedScene
		if packed == null:
			push_error("Cannot load scene %s" % path)
			quit(1)
			return
		var scene: Node = packed.instantiate()
		root.add_child(scene)
		await process_frame
		await process_frame
		var loading: int = Time.get_ticks_msec() - start
		for i: int in warm_up:
			await process_frame
		var gpu: Array[float] = []
		var from: int = Time.get_ticks_usec()
		for i: int in frames:
			await process_frame
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
		var fps: float = frames / ((Time.get_ticks_usec() - from) / 1000000.0)
		gpu.sort()
		print("PERF %s %d %.3f %.3f %.0f" % [path, loading, gpu[frames / 2], gpu[mini(frames - 1, int(frames * 0.95))], fps])
		scene.free()
	quit(0)

extends SceneTree
## Run by save_timing_test.gd in its own process: a boss reward, then quitting in the same frame.


func _initialize() -> void:
	# After this signal no other one comes in the frame, as for a node in the running game.
	process_frame.connect(_win_and_quit, CONNECT_ONE_SHOT)


func _win_and_quit() -> void:
	var progress: LastingProgress = SaveGame.new(OS.get_cmdline_user_args()[0]).load_progress(true)
	progress.character(&"paladin").gain_xp(150)
	progress.weapons.gain_essence(3)
	quit()

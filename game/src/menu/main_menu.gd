class_name MainMenu
extends Node
## Connects the menu, the save, the settings and the campfire world, and runs the launch.

## Loaded by New Game. Replace it when the first real level exists.
@export_file("*.tscn") var first_level: String = "res://scenes/main.tscn"
@export var new_game_flight: float = 5.0
@export var continue_flight: float = 2.0
@export var fade_time: float = 0.5
@export var save_path: String = SaveGame.DEFAULT_PATH
@export var settings_path: String = GameSettings.DEFAULT_PATH

var save: SaveGame
var settings: GameSettings
var launch: LaunchSequence = LaunchSequence.new()
## Tests replace these, so they do not change the running scene or close the game.
var open_level: Callable = _open_level
var quit_game: Callable = _quit_game
var apply_window: Callable = _apply_window
var _level: String = ""

@onready var screen: MenuScreen = $Interface/Screen
@onready var party: CampfireParty = $World/Party
@onready var _camera: MenuCamera = $World/Camera
@onready var _fade: ColorRect = $Interface/Fade
@onready var _audio: MenuAudio = $Audio
@onready var _music: MenuMusic = $Music


func _ready() -> void:
	save = SaveGame.new(save_path)
	settings = GameSettings.new(settings_path)
	settings.apply_volume()
	# Screenshots and tests add the menu by hand and keep their own window.
	if get_tree().current_scene == self:
		apply_window.call()
	party.set_players(["local"])
	screen.setup(save.status(), settings)
	screen.continue_chosen.connect(_on_continue)
	screen.new_game_confirmed.connect(_on_new_game)
	screen.volume_changed.connect(_on_volume_changed)
	screen.fullscreen_changed.connect(_on_fullscreen_changed)
	screen.quit_chosen.connect(func() -> void: quit_game.call())
	screen.selection_moved.connect(_audio.play_move)
	screen.item_pressed.connect(_audio.play_choose)
	launch.finished.connect(_on_launch_finished)


func _process(delta: float) -> void:
	_music.advance(delta)
	launch.advance(delta)
	_camera.flight = launch.flight()
	_fade.color.a = launch.darkness()


func _input(event: InputEvent) -> void:
	if launch.state == LaunchSequence.State.IDLE:
		return
	if _is_button_press(event):
		if launch.state == LaunchSequence.State.FLYING:
			_music.leave(fade_time)
		launch.skip()
	get_viewport().set_input_as_handled()


func _is_button_press(event: InputEvent) -> bool:
	# Triggers arrive as motion. Sticks do not count, because they drift.
	var motion: InputEventJoypadMotion = event as InputEventJoypadMotion
	if motion != null:
		return motion.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT] and motion.axis_value > 0.5
	var is_button: bool = event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton
	return is_button and event.is_pressed() and not event.is_echo()


func _on_continue() -> void:
	var level: String = save.level()
	if level.is_empty():
		# The file broke after the menu opened.
		screen.setup(save.status(), settings)
		screen.show_message("The save could not be loaded.")
		return
	_start(level, continue_flight)


func _on_new_game() -> void:
	if launch.state != LaunchSequence.State.IDLE:
		return
	if save.create(first_level) != OK:
		screen.show_list(MenuModel.Item.NEW_GAME)
		screen.show_message("Saving failed.")
		return
	_start(save.level(), new_game_flight)


func _start(level: String, flight_time: float) -> void:
	if not launch.start(flight_time, fade_time):
		return
	_level = level
	screen.fade_out()
	_audio.play_launch()
	_music.leave(flight_time)


func _on_launch_finished() -> void:
	if open_level.call(_level) != false:
		return
	# Back to a working menu instead of a black screen.
	launch = LaunchSequence.new()
	launch.finished.connect(_on_launch_finished)
	_music.start()
	screen.setup(save.status(), settings)
	screen.show_message("The level could not be loaded.")


func _on_volume_changed() -> void:
	settings.apply_volume()
	_save_settings()


func _on_fullscreen_changed() -> void:
	apply_window.call()
	_save_settings()


func _save_settings() -> void:
	if settings.save() != OK:
		screen.show_message("The settings could not be saved.")


func _open_level(level: String) -> bool:
	return get_tree().change_scene_to_file(level) == OK


func _apply_window() -> void:
	settings.apply_window(get_window())


func _quit_game() -> void:
	get_tree().quit()

class_name GameSettings
extends RefCounted
## Volume and window mode, kept between runs.

const DEFAULT_PATH: String = "user://settings.cfg"
const VOLUME_STEP: int = 5
const DEFAULT_VOLUME: int = 80

var path: String
var volume: int = DEFAULT_VOLUME:
	set(value):
		volume = clampi(roundi(value / float(VOLUME_STEP)) * VOLUME_STEP, 0, 100)
var fullscreen: bool = true


func _init(settings_path: String = DEFAULT_PATH) -> void:
	path = settings_path
	_read()


func save() -> Error:
	var file: ConfigFile = ConfigFile.new()
	file.set_value("audio", "volume", volume)
	file.set_value("display", "fullscreen", fullscreen)
	return file.save(path)


func apply_volume() -> void:
	var bus: int = AudioServer.get_bus_index(&"Master")
	AudioServer.set_bus_mute(bus, volume == 0)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volume / 100.0, 0.001)))


func apply_window(window: Window) -> void:
	window.mode = Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED


func _read() -> void:
	var file: ConfigFile = ConfigFile.new()
	if not FileAccess.file_exists(path) or file.load(path) != OK:
		return
	var saved_volume: Variant = file.get_value("audio", "volume", DEFAULT_VOLUME)
	if saved_volume is int:
		volume = saved_volume
	var saved_fullscreen: Variant = file.get_value("display", "fullscreen", true)
	if saved_fullscreen is bool:
		fullscreen = saved_fullscreen

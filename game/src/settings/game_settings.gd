class_name GameSettings
extends RefCounted
## Volumes and window mode, kept between runs.

const DEFAULT_PATH: String = "user://settings.cfg"
const VOLUME_STEP: int = 5
const DEFAULT_VOLUME: int = 80
const DEFAULT_PART_VOLUME: int = 100
const MUSIC_BUS: StringName = &"Music"
const EFFECTS_BUS: StringName = &"Effects"

var path: String
var volume: int = DEFAULT_VOLUME:
	set(value):
		volume = _to_step(value)
## Both are a part of the main volume.
var music: int = DEFAULT_PART_VOLUME:
	set(value):
		music = _to_step(value)
var effects: int = DEFAULT_PART_VOLUME:
	set(value):
		effects = _to_step(value)
var fullscreen: bool = true


func _init(settings_path: String = DEFAULT_PATH) -> void:
	path = settings_path
	_read()


func save() -> Error:
	var file: ConfigFile = ConfigFile.new()
	file.set_value("audio", "volume", volume)
	file.set_value("audio", "music", music)
	file.set_value("audio", "effects", effects)
	file.set_value("display", "fullscreen", fullscreen)
	return file.save(path)


func apply_volume() -> void:
	_apply_to_bus(&"Master", volume)
	_apply_to_bus(MUSIC_BUS, music)
	_apply_to_bus(EFFECTS_BUS, effects)


func apply_window(window: Window) -> void:
	window.mode = Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED


static func _to_step(value: int) -> int:
	return clampi(roundi(value / float(VOLUME_STEP)) * VOLUME_STEP, 0, 100)


func _apply_to_bus(bus_name: StringName, percent: int) -> void:
	var bus: int = AudioServer.get_bus_index(bus_name)
	AudioServer.set_bus_mute(bus, percent == 0)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(percent / 100.0, 0.001)))


func _read() -> void:
	var file: ConfigFile = ConfigFile.new()
	if not FileAccess.file_exists(path) or file.load(path) != OK:
		return
	var saved_volume: Variant = file.get_value("audio", "volume", DEFAULT_VOLUME)
	if saved_volume is int:
		volume = saved_volume
	# Older files have only the main volume.
	var saved_music: Variant = file.get_value("audio", "music", DEFAULT_PART_VOLUME)
	if saved_music is int:
		music = saved_music
	var saved_effects: Variant = file.get_value("audio", "effects", DEFAULT_PART_VOLUME)
	if saved_effects is int:
		effects = saved_effects
	var saved_fullscreen: Variant = file.get_value("display", "fullscreen", true)
	if saved_fullscreen is bool:
		fullscreen = saved_fullscreen

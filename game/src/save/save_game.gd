class_name SaveGame
extends RefCounted
## The single save slot. It only knows which level to start: full game state comes later.

enum Status { NONE, VALID, CORRUPT }

const DEFAULT_PATH: String = "user://save.json"
const VERSION: int = 1

var path: String


func _init(save_path: String = DEFAULT_PATH) -> void:
	path = save_path


func status() -> Status:
	if not FileAccess.file_exists(path):
		return Status.NONE
	return Status.CORRUPT if level().is_empty() else Status.VALID


## The level to load, or an empty string when there is no usable save. Never changes the file.
func level() -> String:
	if not FileAccess.file_exists(path):
		return ""
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_bytes(path).get_string_from_utf8()) != OK or not json.data is Dictionary:
		return ""
	var data: Dictionary = json.data
	var version: Variant = data.get("version")
	var target: Variant = data.get("level")
	if not version is float or version != float(VERSION) or not target is String:
		return ""
	return target if is_level(target) else ""


## Replaces the save. The old one stays intact when writing fails.
func create(level_path: String) -> Error:
	# The inspector stores scenes as uid://, which would not survive in a save.
	level_path = ResourceUID.ensure_path(level_path)
	if not is_level(level_path):
		return ERR_INVALID_PARAMETER
	var temporary: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify({"version": VERSION, "level": level_path}, "\t"))
	var error: Error = file.get_error()
	file.close()
	if error != OK:
		DirAccess.remove_absolute(temporary)
		return error
	return publish(temporary, level_path)


## Turns a written file into the save. A full disk may only show after closing, so read it back.
func publish(temporary: String, level_path: String) -> Error:
	if SaveGame.new(temporary).level() != level_path:
		DirAccess.remove_absolute(temporary)
		return ERR_FILE_CORRUPT
	return DirAccess.rename_absolute(temporary, path)


static func is_level(level_path: String) -> bool:
	return level_path.begins_with("res://") and level_path.ends_with(".tscn") and ResourceLoader.exists(level_path)

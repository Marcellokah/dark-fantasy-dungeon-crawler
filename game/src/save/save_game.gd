class_name SaveGame
extends RefCounted
## The single save slot: which level to start, and the lasting progress. A run itself is not saved.

enum Status { NONE, VALID, CORRUPT }

const DEFAULT_PATH: String = "user://save.json"
const VERSION: int = 2
## The first version knew only the level. Its progress counts as empty.
const LEVEL_ONLY_VERSION: int = 1

var path: String


func _init(save_path: String = DEFAULT_PATH) -> void:
	path = save_path


func status() -> Status:
	if not FileAccess.file_exists(path):
		return Status.NONE
	return Status.CORRUPT if level().is_empty() else Status.VALID


## The level to load, or an empty string when there is no usable save. Never changes the file.
func level() -> String:
	var progress: LastingProgress = _read()
	return "" if progress == null else progress.level_path


## The saved progress, which saves itself here from now on. Null when there is no usable save.
## Loading alone never changes the file.
func load_progress() -> LastingProgress:
	var progress: LastingProgress = _read()
	if progress != null:
		progress.keep_in(self)
	return progress


## Starts a new game: replaces the save, also a damaged one, with empty progress.
## The old one stays intact when writing fails.
func create(level_path: String) -> Error:
	# The inspector stores scenes as uid://, which would not survive in a save.
	return _write(LastingProgress.new(ResourceUID.ensure_path(level_path)))


## Updates the save. The old one stays intact when writing fails, and a damaged one is never replaced here.
func store(progress: LastingProgress) -> Error:
	return ERR_FILE_CORRUPT if status() == Status.CORRUPT else _write(progress)


## Turns a written file into the save. A full disk may only show after closing, so read it back.
func publish(temporary: String, level_path: String) -> Error:
	if SaveGame.new(temporary).level() != level_path:
		DirAccess.remove_absolute(temporary)
		return ERR_FILE_CORRUPT
	return DirAccess.rename_absolute(temporary, path)


static func is_level(level_path: String) -> bool:
	return level_path.begins_with("res://") and level_path.ends_with(".tscn") and ResourceLoader.exists(level_path)


func _write(progress: LastingProgress) -> Error:
	if not is_level(progress.level_path):
		return ERR_INVALID_PARAMETER
	var temporary: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var data: Dictionary[String, Variant] = {
		"version": VERSION,
		"level": progress.level_path,
		"progress": progress.to_dict(),
	}
	file.store_string(JSON.stringify(data, "\t"))
	var error: Error = file.get_error()
	file.close()
	if error != OK:
		DirAccess.remove_absolute(temporary)
		return error
	return publish(temporary, progress.level_path)


## The content of the file, or null when it is missing, damaged or from a newer version.
func _read() -> LastingProgress:
	if not FileAccess.file_exists(path):
		return null
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_bytes(path).get_string_from_utf8()) != OK or not json.data is Dictionary:
		return null
	var data: Dictionary = json.data
	var version: Variant = data.get("version")
	var target: Variant = data.get("level")
	if not version is float or not target is String or not is_level(target):
		return null
	if version == float(LEVEL_ONLY_VERSION):
		return LastingProgress.new(target)
	var progress: Variant = data.get("progress")
	if version != float(VERSION) or not progress is Dictionary:
		return null
	return LastingProgress.from_dict(progress, target)

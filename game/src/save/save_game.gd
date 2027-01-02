class_name SaveGame
extends RefCounted
## The single save slot: which level to start, and the lasting progress. A run itself is not saved.
## While the file is being replaced, the old save waits next to it as .bak. If the game stops right then, the
## .bak is the save until the next write. The .tmp never is: it may belong to a New Game that failed.

enum Status { NONE, VALID, CORRUPT }

const DEFAULT_PATH: String = "user://save.json"
const VERSION: int = 2
## The first version knew only the level. Its progress counts as empty.
const LEVEL_ONLY_VERSION: int = 1

## How many times each file got a new game since the start, by full path. Progress from before cannot write.
static var _new_games: Dictionary[String, int] = {}

var path: String


func _init(save_path: String = DEFAULT_PATH) -> void:
	path = save_path


func status() -> Status:
	LastingProgress.write_waiting()
	return _status()


## The level to load, or an empty string when there is no usable save. Never changes the file.
func level() -> String:
	var progress: LastingProgress = _read()
	return "" if progress == null else progress.level_path


## The saved progress, which saves itself here from now on. Null when there is no usable save.
## Loading alone never changes the file.
## The running game passes true: then all changes of a frame go into one write at its end, also when the game quits
## in that frame. Without it every single change is written before the call that made it returns.
func load_progress(at_frame_end: bool = false) -> LastingProgress:
	var progress: LastingProgress = _read()
	if progress != null:
		progress.keep_in(self, at_frame_end)
	return progress


## Starts a new game: replaces the save, also a damaged one, with empty progress.
## The old one stays intact when writing fails. After a success, progress loaded earlier can no longer write.
func create(level_path: String) -> Error:
	LastingProgress.write_waiting()
	# The inspector stores scenes as uid://, which would not survive in a save.
	var error: Error = _write(LastingProgress.new(ResourceUID.ensure_path(level_path)))
	if error == OK:
		_new_games[_full_path()] = new_games() + 1
	return error


## Updates the save. The old one stays intact when writing fails, and a damaged one is never replaced here.
## ERR_UNAVAILABLE when a new game has begun since the progress was loaded.
func store(progress: LastingProgress) -> Error:
	if progress.loaded_in != new_games():
		return ERR_UNAVAILABLE
	return ERR_FILE_CORRUPT if _status() == Status.CORRUPT else _write(progress)


## How many times this file got a new game since the start of the program.
func new_games() -> int:
	return _new_games.get(_full_path(), 0)


## Turns a written file into the save. A full disk may only show after closing, so read it back.
## Windows deletes the target before renaming over it, so the old save is set aside first.
func publish(temporary: String, level_path: String) -> Error:
	var written: LastingProgress = _read_file(temporary)
	if written == null or written.level_path != level_path:
		DirAccess.remove_absolute(temporary)
		return ERR_FILE_CORRUPT
	var error: Error = OK
	var set_aside: bool = FileAccess.file_exists(path)
	if set_aside:
		error = DirAccess.rename_absolute(path, _backup())
	if error == OK:
		error = DirAccess.rename_absolute(temporary, path)
		if error != OK and set_aside:
			# If even this fails, the save is read from the backup.
			DirAccess.rename_absolute(_backup(), path)
	if error != OK:
		DirAccess.remove_absolute(temporary)
	elif FileAccess.file_exists(_backup()):
		DirAccess.remove_absolute(_backup())
	return error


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


func _backup() -> String:
	return path + ".bak"


## One file, however its path is written.
func _full_path() -> String:
	return ProjectSettings.globalize_path(path).simplify_path()


## The file that counts as the save now. The backup only does while the save itself is missing.
func _current_file() -> String:
	return _backup() if not FileAccess.file_exists(path) and FileAccess.file_exists(_backup()) else path


func _status() -> Status:
	if not FileAccess.file_exists(_current_file()):
		return Status.NONE
	return Status.CORRUPT if _read_file(_current_file()) == null else Status.VALID


func _read() -> LastingProgress:
	LastingProgress.write_waiting()
	return _read_file(_current_file())


## The content of a file, or null when it is missing, damaged or from a newer version.
static func _read_file(file_path: String) -> LastingProgress:
	if not FileAccess.file_exists(file_path):
		return null
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_bytes(file_path).get_string_from_utf8()) != OK or not json.data is Dictionary:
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

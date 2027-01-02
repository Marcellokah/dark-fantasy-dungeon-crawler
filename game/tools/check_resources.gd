extends SceneTree
## Loads every script, scene and resource outside addons/, so a broken file
## fails even when no test touches it.

const EXTENSIONS: Array[String] = ["gd", "tscn", "tres", "gdshader"]
const SKIPPED: Array[String] = ["addons", "reports"]


## Not in _init(): the names of the autoloads are not known yet there.
func _initialize() -> void:
	var failed: Array[String] = []
	var checked: int = _check("res://", failed)
	for path: String in failed:
		print("BROKEN %s" % path)
	print("CHECKED %d BROKEN %d" % [checked, failed.size()])
	quit(1 if failed.size() > 0 else 0)


func _check(dir_path: String, failed: Array[String]) -> int:
	var count: int = 0
	for dir: String in DirAccess.get_directories_at(dir_path):
		if dir.begins_with(".") or (dir_path == "res://" and dir in SKIPPED):
			continue
		count += _check(dir_path.path_join(dir), failed)
	for file: String in DirAccess.get_files_at(dir_path):
		if file.get_extension() not in EXTENSIONS:
			continue
		count += 1
		var path: String = dir_path.path_join(file)
		var res: Resource = load(path)
		if res == null or (res is GDScript and not (res as GDScript).can_instantiate() and not (res as GDScript).is_abstract()):
			failed.append(path)
	return count

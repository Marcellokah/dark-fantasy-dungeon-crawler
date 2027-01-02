extends GdUnitTestSuite

const LEVEL: String = "res://scenes/main.tscn"
const PATH: String = "user://test_save_game.json"

var _save: SaveGame


func before_test() -> void:
	_save = SaveGame.new(PATH)
	_clean()


func after_test() -> void:
	_clean()


func test_no_file_means_no_save() -> void:
	assert_int(_save.status()).is_equal(SaveGame.Status.NONE)
	assert_str(_save.level()).is_empty()


func test_created_save_is_valid_and_keeps_the_level() -> void:
	assert_int(_save.create(LEVEL)).is_equal(OK)
	assert_int(_save.status()).is_equal(SaveGame.Status.VALID)
	assert_str(SaveGame.new(PATH).level()).is_equal(LEVEL)
	assert_bool(FileAccess.file_exists(PATH + ".tmp")).is_false()


func test_creating_again_replaces_the_only_save() -> void:
	_write('{"version": 1, "level": "res://scenes/main.tscn", "old": true}')
	assert_int(_save.create(LEVEL)).is_equal(OK)
	assert_str(FileAccess.get_file_as_string(PATH)).not_contains("old")
	assert_int(_save.status()).is_equal(SaveGame.Status.VALID)


@warning_ignore("unused_parameter")
func test_broken_save_is_corrupt_and_untouched(content: String, test_parameters: Array = [
	[""],
	["not json {"],
	["[]"],
	["null"],
	['{"version": 1}'],
	['{"level": "res://scenes/main.tscn"}'],
	['{"version": "1", "level": "res://scenes/main.tscn"}'],
	['{"version": 2, "level": "res://scenes/main.tscn"}'],
	['{"version": 1, "level": 5}'],
	['{"version": 1, "level": "res://scenes/missing.tscn"}'],
	['{"version": 1, "level": "user://evil.tscn"}'],
]) -> void:
	_write(content)
	assert_int(_save.status()).is_equal(SaveGame.Status.CORRUPT)
	assert_str(_save.level()).is_empty()
	assert_str(FileAccess.get_file_as_string(PATH)).is_equal(content)


func test_unknown_level_is_refused_and_keeps_the_old_save() -> void:
	_save.create(LEVEL)
	assert_int(_save.create("res://scenes/missing.tscn")).is_equal(ERR_INVALID_PARAMETER)
	assert_str(_save.level()).is_equal(LEVEL)


func test_half_written_file_never_replaces_the_save() -> void:
	_save.create(LEVEL)
	var temporary: FileAccess = FileAccess.open(PATH + ".tmp", FileAccess.WRITE)
	temporary.store_string('{"version": 1, "lev')
	temporary.close()
	assert_int(_save.publish(PATH + ".tmp", LEVEL)).is_not_equal(OK)
	assert_str(_save.level()).is_equal(LEVEL)
	assert_bool(FileAccess.file_exists(PATH + ".tmp")).is_false()


func test_failed_write_is_reported() -> void:
	assert_int(SaveGame.new("user://missing_folder/save.json").create(LEVEL)).is_not_equal(OK)


func _write(content: String) -> void:
	var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(content)
	file.close()


func _clean() -> void:
	for path: String in [PATH, PATH + ".tmp"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)

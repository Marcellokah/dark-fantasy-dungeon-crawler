extends GdUnitTestSuite
## Replacing the save takes several steps. Whichever one is the last, a usable save must remain.

const LEVEL: String = "res://scenes/main.tscn"
const PATH: String = "user://test_save_backup.json"
const TEMPORARY: String = PATH + ".tmp"
const BACKUP: String = PATH + ".bak"

var _save: SaveGame


func before_test() -> void:
	_clean()
	_save = SaveGame.new(PATH)
	_save.create(LEVEL)
	_save.load_progress().character(&"paladin").gain_xp(50)


func after_test() -> void:
	_clean()


func test_a_finished_save_leaves_no_other_file() -> void:
	assert_int(_xp()).is_equal(50)
	assert_bool(FileAccess.file_exists(BACKUP)).is_false()
	assert_bool(FileAccess.file_exists(TEMPORARY)).is_false()


func test_a_temporary_file_held_open_does_not_cost_the_save() -> void:
	var progress: LastingProgress = _save.load_progress()
	_copy(PATH, TEMPORARY)
	# Windows refuses to rename an open file, other systems do not mind.
	var reader: FileAccess = FileAccess.open(TEMPORARY, FileAccess.READ)
	progress.character(&"paladin").gain_xp(25)
	var expected: int = 75 if progress.last_error == OK else 50
	if OS.get_name() == "Windows":
		assert_int(progress.last_error).is_not_equal(OK)
	assert_int(_save.status()).is_equal(SaveGame.Status.VALID)
	assert_int(_xp()).is_equal(expected)
	assert_bool(FileAccess.file_exists(PATH)).is_true()
	assert_bool(FileAccess.file_exists(BACKUP)).is_false()
	reader.close()
	assert_int(progress.save_now()).is_equal(OK)
	assert_int(_xp()).is_equal(75)


func test_a_new_game_that_fails_late_keeps_the_old_progress() -> void:
	_copy(PATH, TEMPORARY)
	var reader: FileAccess = FileAccess.open(TEMPORARY, FileAccess.READ)
	var error: Error = _save.create(LEVEL)
	reader.close()
	assert_int(_save.status()).is_equal(SaveGame.Status.VALID)
	assert_int(_xp()).is_equal(0 if error == OK else 50)


func test_an_interrupted_replacement_is_read_from_the_backup() -> void:
	_interrupt()
	var before: String = FileAccess.get_file_as_string(BACKUP)
	assert_int(_save.status()).is_equal(SaveGame.Status.VALID)
	assert_str(_save.level()).is_equal(LEVEL)
	assert_int(_xp()).is_equal(50)
	# Reading changes nothing.
	assert_str(FileAccess.get_file_as_string(BACKUP)).is_equal(before)
	assert_bool(FileAccess.file_exists(PATH)).is_false()


func test_an_interrupted_new_game_gives_back_the_old_progress_not_the_empty_one() -> void:
	var other: SaveGame = SaveGame.new(TEMPORARY)
	other.create(LEVEL)
	_interrupt()
	assert_int(_xp()).is_equal(50)


func test_the_next_gain_after_an_interruption_makes_a_whole_save_again() -> void:
	_interrupt()
	_save.load_progress().character(&"paladin").gain_xp(25)
	assert_bool(FileAccess.file_exists(PATH)).is_true()
	assert_int(_xp()).is_equal(75)
	_assert_nothing_comes_back()


func test_a_new_game_after_an_interruption_forgets_the_backup() -> void:
	_interrupt()
	assert_int(_save.create(LEVEL)).is_equal(OK)
	assert_int(_xp()).is_equal(0)
	_assert_nothing_comes_back()


func test_a_write_that_fails_after_an_interruption_keeps_the_backup() -> void:
	_interrupt()
	var progress: LastingProgress = _save.load_progress()
	DirAccess.make_dir_absolute(TEMPORARY)
	progress.character(&"paladin").gain_xp(25)
	assert_int(progress.last_error).is_not_equal(OK)
	assert_int(_save.create(LEVEL)).is_not_equal(OK)
	assert_int(_xp()).is_equal(50)


func test_a_backup_left_next_to_the_save_is_ignored_and_goes_away() -> void:
	_copy(PATH, BACKUP)
	_save.create(LEVEL)
	_save.load_progress().character(&"mage").gain_xp(10)
	# Stopped after the new save was in place, but before the backup was gone.
	_write(BACKUP, FileAccess.get_file_as_string(PATH).replace('"xp": 10', '"xp": 99'))
	assert_int(_save.load_progress().character(&"mage").total_xp).is_equal(10)
	_save.load_progress().character(&"mage").gain_xp(10)
	assert_int(_save.load_progress().character(&"mage").total_xp).is_equal(20)
	_assert_nothing_comes_back()


func test_a_damaged_save_is_not_hidden_by_a_backup() -> void:
	_copy(PATH, BACKUP)
	_write(PATH, "broken {")
	assert_int(_save.status()).is_equal(SaveGame.Status.CORRUPT)
	assert_object(_save.load_progress()).is_null()
	assert_str(FileAccess.get_file_as_string(PATH)).is_equal("broken {")
	assert_int(_save.create(LEVEL)).is_equal(OK)
	assert_int(_xp()).is_equal(0)
	_assert_nothing_comes_back()


## A New Game over a damaged save was interrupted: the damaged one is still the only save.
func test_a_damaged_backup_alone_counts_as_a_damaged_save() -> void:
	var progress: LastingProgress = _save.load_progress()
	_interrupt()
	_write(BACKUP, "broken {")
	assert_int(_save.status()).is_equal(SaveGame.Status.CORRUPT)
	assert_str(_save.level()).is_empty()
	progress.character(&"paladin").gain_xp(25)
	assert_int(progress.last_error).is_equal(ERR_FILE_CORRUPT)
	assert_str(FileAccess.get_file_as_string(BACKUP)).is_equal("broken {")
	assert_int(_save.create(LEVEL)).is_equal(OK)
	assert_int(_xp()).is_equal(0)


func test_a_save_that_cannot_be_set_aside_stays_as_it_is() -> void:
	var progress: LastingProgress = _save.load_progress()
	# A folder in the place of the backup makes the first step impossible.
	DirAccess.make_dir_absolute(BACKUP)
	progress.character(&"paladin").gain_xp(25)
	assert_int(progress.last_error).is_not_equal(OK)
	assert_int(_xp()).is_equal(50)
	assert_bool(FileAccess.file_exists(TEMPORARY)).is_false()
	DirAccess.remove_absolute(BACKUP)
	assert_int(progress.save_now()).is_equal(OK)
	assert_int(_xp()).is_equal(75)


## The state after stopping between setting the old save aside and putting the new one in its place.
func _interrupt() -> void:
	assert_int(DirAccess.rename_absolute(PATH, BACKUP)).is_equal(OK)


func _assert_nothing_comes_back() -> void:
	assert_bool(FileAccess.file_exists(BACKUP)).is_false()
	DirAccess.remove_absolute(PATH)
	assert_int(_save.status()).is_equal(SaveGame.Status.NONE)


## What the next start of the game would read, or -1 without a usable save.
func _xp() -> int:
	var progress: LastingProgress = SaveGame.new(PATH).load_progress()
	return -1 if progress == null else progress.character(&"paladin").total_xp


func _copy(from: String, to: String) -> void:
	_write(to, FileAccess.get_file_as_string(from))


func _write(path: String, content: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(content)
	file.close()


func _clean() -> void:
	for path: String in [PATH, TEMPORARY, BACKUP, TEMPORARY + ".tmp", TEMPORARY + ".bak"]:
		if FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path):
			DirAccess.remove_absolute(path)

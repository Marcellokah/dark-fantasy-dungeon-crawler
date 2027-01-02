extends GdUnitTestSuite
## When the save is written in the running game, and which progress may write it.

const LEVEL: String = "res://scenes/main.tscn"
const PATH: String = "user://test_save_timing.json"
const TEMPORARY: String = PATH + ".tmp"

var _save: SaveGame
var _errors: Array[Error] = []


func before_test() -> void:
	_clean()
	_errors.clear()
	_save = SaveGame.new(PATH)
	_save.create(LEVEL)


func after_test() -> void:
	# Nothing may stay behind for the next test.
	await get_tree().process_frame
	_clean()


func test_changes_in_one_frame_are_written_once() -> void:
	var progress: LastingProgress = _play()
	var before: String = FileAccess.get_file_as_string(PATH)
	# Every attempt to write fails and reports, so the reports count the writes.
	DirAccess.make_dir_absolute(TEMPORARY)
	progress.character(&"paladin").gain_xp(150)
	progress.character(&"mage").gain_xp(150)
	progress.weapons.gain_essence(3)
	assert_array(_errors).is_empty()
	await get_tree().process_frame
	assert_int(_errors.size()).is_equal(1)
	assert_int(progress.last_error).is_equal(_errors[0])
	assert_str(FileAccess.get_file_as_string(PATH)).is_equal(before)
	# The next change brings everything along.
	DirAccess.remove_absolute(TEMPORARY)
	progress.weapons.gain_essence(1)
	await get_tree().process_frame
	assert_int(_errors.size()).is_equal(1)
	assert_int(progress.last_error).is_equal(OK)
	_assert_file(150, 4)


func test_every_frame_with_a_change_is_written_without_reading_it() -> void:
	var progress: LastingProgress = _play()
	for i: int in 3:
		progress.character(&"paladin").gain_xp(10)
		progress.weapons.gain_essence(1)
		await get_tree().process_frame
		_assert_file(10 * (i + 1), i + 1)
	assert_array(_errors).is_empty()


func test_a_change_is_written_even_when_nobody_keeps_the_progress() -> void:
	_save.load_progress(true).character(&"paladin").gain_xp(50)
	await get_tree().process_frame
	_assert_file(50, 0)


func test_reading_in_the_same_frame_already_sees_the_change() -> void:
	var progress: LastingProgress = _play()
	progress.character(&"paladin").gain_xp(50)
	var later: LastingProgress = SaveGame.new(PATH).load_progress(true)
	assert_int(later.character(&"paladin").total_xp).is_equal(50)
	later.weapons.gain_essence(2)
	await get_tree().process_frame
	_assert_file(50, 2)


func test_a_waiting_change_never_overwrites_a_newer_one() -> void:
	var first: LastingProgress = _play()
	var second: LastingProgress = _save.load_progress()
	first.character(&"paladin").gain_xp(50)
	second.weapons.gain_essence(5)
	await get_tree().process_frame
	_assert_file(0, 5)


func test_the_status_knows_about_a_waiting_change() -> void:
	var progress: LastingProgress = _play()
	DirAccess.remove_absolute(PATH)
	progress.character(&"paladin").gain_xp(50)
	assert_int(_save.status()).is_equal(SaveGame.Status.VALID)


func test_quitting_in_the_frame_of_the_change_keeps_it() -> void:
	var output: Array = []
	var code: int = OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"),
		"-s", "res://tests/save/quit_after_gain.gd", "--", PATH], output, true)
	assert_int(code).override_failure_message(str(output)).is_equal(0)
	_assert_file(150, 3)


@warning_ignore("unused_parameter")
func test_progress_from_before_a_new_game_cannot_write(at_frame_end: bool, test_parameters: Array = [[false], [true]]) -> void:
	var old: LastingProgress = _save.load_progress(at_frame_end)
	old.character(&"paladin").gain_xp(500)
	# The menu has its own SaveGame, and may spell the path in another way.
	assert_int(SaveGame.new(ProjectSettings.globalize_path(PATH)).create(LEVEL)).is_equal(OK)
	old.character(&"paladin").gain_xp(50)
	old.weapons.gain_essence(5)
	assert_int(old.save_now()).is_not_equal(OK)
	await get_tree().process_frame
	_assert_file(0, 0)
	var fresh: LastingProgress = _save.load_progress(at_frame_end)
	fresh.character(&"paladin").gain_xp(10)
	await get_tree().process_frame
	assert_int(fresh.last_error).is_equal(OK)
	_assert_file(10, 0)


func test_a_new_game_in_the_frame_of_a_change_reports_no_failure() -> void:
	var old: LastingProgress = _play()
	old.character(&"paladin").gain_xp(500)
	assert_int(_save.create(LEVEL)).is_equal(OK)
	await get_tree().process_frame
	assert_array(_errors).is_empty()
	_assert_file(0, 0)


func test_progress_goes_on_saving_when_the_new_game_failed() -> void:
	var progress: LastingProgress = _save.load_progress()
	DirAccess.make_dir_absolute(TEMPORARY)
	assert_int(_save.create(LEVEL)).is_not_equal(OK)
	DirAccess.remove_absolute(TEMPORARY)
	progress.character(&"paladin").gain_xp(50)
	assert_int(progress.last_error).is_equal(OK)
	_assert_file(50, 0)


func test_a_new_game_in_another_file_changes_nothing_here() -> void:
	var progress: LastingProgress = _save.load_progress()
	var other: SaveGame = SaveGame.new(PATH + ".other")
	assert_int(other.create(LEVEL)).is_equal(OK)
	progress.character(&"paladin").gain_xp(50)
	assert_int(progress.last_error).is_equal(OK)
	_assert_file(50, 0)


## The progress as the running game uses it.
func _play() -> LastingProgress:
	var progress: LastingProgress = _save.load_progress(true)
	progress.save_failed.connect(func(error: Error) -> void: _errors.append(error))
	return progress


## Looks into the file itself: SaveGame writes what is waiting before it reads.
func _assert_file(paladin_xp: int, essence: int) -> void:
	var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	assert_int(int(content["progress"]["characters"]["paladin"]["xp"])).is_equal(paladin_xp)
	assert_int(int(content["progress"]["weapons"]["essence"])).is_equal(essence)


func _clean() -> void:
	for path: String in [PATH, TEMPORARY, PATH + ".bak", PATH + ".other"]:
		if FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path):
			DirAccess.remove_absolute(path)

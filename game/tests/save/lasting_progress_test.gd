extends GdUnitTestSuite
## Criterion 1 of docs/specs/002-progression.md, as far as XP and boss essence go, and the save file around it.

const LEVEL: String = "res://scenes/main.tscn"
const PATH: String = "user://test_lasting_progress.json"
const TEMPORARY: String = PATH + ".tmp"
const IDS: Array[StringName] = [&"assassin", &"paladin", &"mage", &"ranger"]

var _save: SaveGame


func before_test() -> void:
	_clean()
	_save = SaveGame.new(PATH)
	_save.create(LEVEL)


func after_test() -> void:
	_clean()


func test_weapon_ids_of_the_characters_match_the_weapon_rules() -> void:
	var from_characters: Dictionary = {}
	for character: CharacterData in LastingProgress.ROSTER.characters:
		from_characters[character.id] = character.weapons.map(func(weapon: NamedEntry) -> StringName: return weapon.id)
	assert_array(from_characters.keys()).contains_exactly(IDS)
	assert_array(LastingProgress.WEAPON_RULES.weapons.keys()).contains_exactly(IDS)
	for id: StringName in IDS:
		assert_array(LastingProgress.WEAPON_RULES.weapons[id]).contains_exactly(from_characters[id])


func test_a_new_game_has_empty_progress() -> void:
	_assert_empty(_save.load_progress())


func test_gains_are_saved_at_once_for_each_character_and_the_shared_weapons() -> void:
	var progress: LastingProgress = _save.load_progress()
	for i: int in IDS.size():
		progress.character(IDS[i]).gain_xp(100 + i)
		assert_int(_reload().character(IDS[i]).total_xp).is_equal(100 + i)
	progress.weapons.gain_essence(7)
	assert_int(_reload().weapons.essence).is_equal(7)
	for i: int in IDS.size():
		assert_int(_reload().character(IDS[i]).total_xp).is_equal(100 + i)
	assert_str(_save.level()).is_equal(LEVEL)
	assert_int(progress.last_error).is_equal(OK)
	assert_bool(FileAccess.file_exists(TEMPORARY)).is_false()


func test_purchases_are_saved_at_once() -> void:
	var progress: LastingProgress = _save.load_progress()
	progress.weapons.gain_essence(20)
	progress.weapons.unlock(&"mace")
	assert_int(_reload().weapons.level(&"mace")).is_equal(1)
	progress.weapons.upgrade(&"mace")
	assert_int(_reload().weapons.level(&"mace")).is_equal(2)
	assert_int(_reload().weapons.essence).is_equal(11)
	var paladin: CharacterProgress = progress.character(&"paladin")
	paladin.gain_xp(12350)
	paladin.unlock(1)
	assert_int(_reload().character(&"paladin").unlocked_skills).is_equal(2)
	paladin.buy_variant(0)
	assert_bool(_reload().character(&"paladin").has_variant(0)).is_true()
	assert_bool(_reload().character(&"paladin").uses_variant(0)).is_false()
	paladin.use_variant(0, true)
	assert_bool(_reload().character(&"paladin").uses_variant(0)).is_true()


func test_loaded_progress_goes_on_saving() -> void:
	_save.load_progress().character(&"mage").gain_xp(50)
	var later: LastingProgress = _reload()
	later.character(&"mage").gain_xp(50)
	later.weapons.gain_essence(1)
	assert_int(_reload().character(&"mage").total_xp).is_equal(100)
	assert_int(_reload().weapons.essence).is_equal(1)


func test_a_new_game_forgets_the_old_progress() -> void:
	var progress: LastingProgress = _save.load_progress()
	progress.character(&"paladin").gain_xp(500)
	progress.weapons.gain_essence(5)
	_save.create(LEVEL)
	_assert_empty(_save.load_progress())


func test_unknown_character_is_null() -> void:
	assert_object(_save.load_progress().character(&"bard")).is_null()


func test_no_save_gives_no_progress() -> void:
	DirAccess.remove_absolute(PATH)
	assert_object(_save.load_progress()).is_null()


func test_version_one_keeps_its_level_and_starts_empty() -> void:
	var old: String = '{"version": 1, "level": "%s"}' % LEVEL
	_write(old)
	assert_int(_save.status()).is_equal(SaveGame.Status.VALID)
	var progress: LastingProgress = _save.load_progress()
	_assert_empty(progress)
	assert_str(progress.level_path).is_equal(LEVEL)
	assert_str(FileAccess.get_file_as_string(PATH)).is_equal(old)
	progress.character(&"paladin").gain_xp(50)
	assert_int(int(_content()["version"])).is_equal(2)
	assert_str(_save.level()).is_equal(LEVEL)
	assert_int(_reload().character(&"paladin").total_xp).is_equal(50)


@warning_ignore("unused_parameter")
func test_damaged_progress_makes_the_save_corrupt_and_stays_untouched(keys: Array, value: Variant, test_parameters: Array = [
	[["version"], 3],
	[["progress"], null],
	[["progress"], []],
	[["progress", "characters"], null],
	[["progress", "characters"], []],
	[["progress", "weapons"], null],
	[["progress", "weapons"], "mace"],
	[["progress", "weapons", "essence"], -1],
	[["progress", "weapons", "levels", "mace"], 6],
	[["progress", "characters", "paladin"], null],
	[["progress", "characters", "paladin", "xp"], "50"],
	[["progress", "characters", "ranger", "unlocked_skills"], 5],
	[["progress", "characters", "bard"], {"xp": 0, "unlocked_skills": 1,
		"owned_variants": [false, false, false, false], "active_variants": [false, false, false, false]}],
]) -> void:
	var content: Dictionary = _content()
	var parent: Dictionary = content
	for key: String in keys.slice(0, -1):
		parent = parent[key]
	parent[keys[-1]] = value
	var text: String = JSON.stringify(content)
	_write(text)
	assert_int(_save.status()).is_equal(SaveGame.Status.CORRUPT)
	assert_str(_save.level()).is_empty()
	assert_object(_save.load_progress()).is_null()
	assert_str(FileAccess.get_file_as_string(PATH)).is_equal(text)


func test_a_character_added_later_starts_empty() -> void:
	_save.load_progress().character(&"paladin").gain_xp(50)
	var content: Dictionary = _content()
	content["progress"]["characters"].erase("ranger")
	_write(JSON.stringify(content))
	assert_int(_reload().character(&"ranger").total_xp).is_equal(0)
	assert_int(_reload().character(&"paladin").total_xp).is_equal(50)


func test_changed_prices_refund_one_character_and_keep_the_rest() -> void:
	var progress: LastingProgress = _save.load_progress()
	progress.weapons.gain_essence(7)
	for id: StringName in [&"paladin", &"mage"]:
		progress.character(id).gain_xp(450)
		progress.character(id).unlock(1)
	# The same as a higher price: the skill costs 2 points, but 449 XP gives only one.
	var content: Dictionary = _content()
	content["progress"]["characters"]["paladin"]["xp"] = 449
	_write(JSON.stringify(content))
	assert_int(_save.status()).is_equal(SaveGame.Status.VALID)
	var loaded: LastingProgress = _reload()
	assert_int(loaded.character(&"paladin").total_xp).is_equal(449)
	assert_int(loaded.character(&"paladin").unlocked_skills).is_equal(1)
	assert_int(loaded.character(&"paladin").free_points()).is_equal(1)
	assert_int(loaded.character(&"mage").unlocked_skills).is_equal(2)
	assert_int(loaded.weapons.essence).is_equal(7)


func test_a_failed_write_keeps_the_old_save_and_is_reported() -> void:
	var progress: LastingProgress = _save.load_progress()
	var errors: Array[Error] = []
	progress.save_failed.connect(func(error: Error) -> void: errors.append(error))
	progress.character(&"paladin").gain_xp(50)
	assert_array(errors).is_empty()
	var before: String = FileAccess.get_file_as_string(PATH)
	# A folder in the place of the temporary file makes writing impossible.
	DirAccess.make_dir_absolute(TEMPORARY)
	progress.weapons.gain_essence(3)
	assert_int(errors.size()).is_equal(1)
	assert_int(errors[0]).is_not_equal(OK)
	assert_int(progress.last_error).is_equal(errors[0])
	assert_str(FileAccess.get_file_as_string(PATH)).is_equal(before)
	assert_int(progress.weapons.essence).is_equal(3)
	# Once writing works again, nothing is missing from the save.
	DirAccess.remove_absolute(TEMPORARY)
	assert_int(progress.save_now()).is_equal(OK)
	assert_int(progress.last_error).is_equal(OK)
	assert_int(errors.size()).is_equal(1)
	assert_int(_reload().weapons.essence).is_equal(3)


func test_a_file_damaged_meanwhile_is_not_overwritten() -> void:
	var progress: LastingProgress = _save.load_progress()
	_write("broken {")
	progress.character(&"paladin").gain_xp(50)
	assert_int(progress.last_error).is_equal(ERR_FILE_CORRUPT)
	assert_str(FileAccess.get_file_as_string(PATH)).is_equal("broken {")


func test_a_file_deleted_meanwhile_is_written_again() -> void:
	var progress: LastingProgress = _save.load_progress()
	DirAccess.remove_absolute(PATH)
	progress.character(&"paladin").gain_xp(50)
	assert_int(_reload().character(&"paladin").total_xp).is_equal(50)


func test_progress_without_a_save_reports_it() -> void:
	assert_int(LastingProgress.new(LEVEL).save_now()).is_equal(ERR_UNCONFIGURED)


func test_an_unknown_level_is_never_stored() -> void:
	var progress: LastingProgress = _save.load_progress()
	progress.level_path = "res://scenes/missing.tscn"
	assert_int(progress.save_now()).is_equal(ERR_INVALID_PARAMETER)
	assert_str(_save.level()).is_equal(LEVEL)


func _assert_empty(progress: LastingProgress) -> void:
	for id: StringName in IDS:
		assert_int(progress.character(id).total_xp).is_equal(0)
		assert_int(progress.character(id).unlocked_skills).is_equal(1)
	assert_int(progress.weapons.essence).is_equal(0)
	assert_int(progress.weapons.level(&"sword_and_shield")).is_equal(1)
	assert_int(progress.weapons.level(&"mace")).is_equal(0)


## What the next start of the game would read.
func _reload() -> LastingProgress:
	return SaveGame.new(PATH).load_progress()


func _content() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(PATH))


func _write(content: String) -> void:
	var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(content)
	file.close()


func _clean() -> void:
	for path: String in [PATH, TEMPORARY]:
		if FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path):
			DirAccess.remove_absolute(path)

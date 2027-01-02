extends GdUnitTestSuite
## Criteria 7, 11 and 12 of docs/specs/011-hub.md: what the hall remembers after the game is started again.

const LEVEL: String = "res://scenes/main.tscn"
const PATH: String = "user://test_hub_save.json"
const TEMPORARY: String = PATH + ".tmp"

var _save: SaveGame
var _paladin: CharacterData = LastingProgress.ROSTER.find(&"paladin")
var _mage: CharacterData = LastingProgress.ROSTER.find(&"mage")


func before_test() -> void:
	_clean()
	_save = SaveGame.new(PATH)
	_save.create(LEVEL)


func after_test() -> void:
	# Nothing may stay behind for the next test.
	await get_tree().process_frame
	_clean()


func test_the_paladin_comes_back_with_the_mace() -> void:
	var progress: LastingProgress = _save.load_progress()
	progress.weapons.gain_essence(6)
	progress.weapons.unlock(&"mace")
	progress.hub.choose_weapon(_paladin, &"mace")
	assert_object(_reload().hub.hero).is_same(_paladin)
	assert_str(_reload().hub.weapon_of(_paladin).id).is_equal("mace")


func test_the_latest_hero_comes_back_and_the_others_keep_their_weapons() -> void:
	var progress: LastingProgress = _save.load_progress()
	progress.weapons.gain_essence(16)
	progress.weapons.unlock(&"mace")
	progress.weapons.unlock(&"bladed_staff")
	progress.hub.choose_weapon(_paladin, &"mace")
	progress.hub.choose_hero(_mage)
	progress.hub.choose_weapon(_mage, &"bladed_staff")
	var loaded: HubMemory = _reload().hub
	assert_object(loaded.hero).is_same(_mage)
	assert_str(loaded.weapon_of(_mage).id).is_equal("bladed_staff")
	assert_str(loaded.weapon_of(_paladin).id).is_equal("mace")
	# Loaded progress goes on saving.
	var later: LastingProgress = _reload()
	later.hub.choose_hero(_paladin)
	assert_object(_reload().hub.hero).is_same(_paladin)


func test_trophies_come_back_and_stay_single() -> void:
	_save.load_progress().hub.defeat_boss(&"gothic_crypt")
	assert_array(_reload().hub.trophies()).is_equal([&"gothic_crypt"])
	assert_int(_reload().hub.candles()).is_equal(17)
	assert_bool(_reload().hub.defeat_boss(&"gothic_crypt")).is_false()
	for zone: StringName in LastingProgress.HUB_RULES.zones:
		_reload().hub.defeat_boss(zone)
	assert_int(_reload().hub.trophies().size()).is_equal(10)
	assert_int(_reload().hub.candles()).is_equal(62)


func test_a_new_game_forgets_the_hall() -> void:
	var progress: LastingProgress = _save.load_progress()
	progress.hub.choose_hero(_mage)
	progress.hub.defeat_boss(&"gothic_crypt")
	_save.create(LEVEL)
	_assert_first_start(_save.load_progress())


func test_a_boss_reward_in_one_frame_is_written_once() -> void:
	var progress: LastingProgress = _save.load_progress(true)
	var errors: Array[Error] = []
	progress.save_failed.connect(func(error: Error) -> void: errors.append(error))
	# Every attempt to write fails and reports, so the reports count the writes.
	DirAccess.make_dir_absolute(TEMPORARY)
	progress.character(&"paladin").gain_xp(150)
	progress.weapons.gain_essence(3)
	progress.hub.defeat_boss(&"gothic_crypt")
	assert_array(errors).is_empty()
	await get_tree().process_frame
	assert_int(errors.size()).is_equal(1)


func test_quitting_right_after_the_boss_keeps_the_trophy() -> void:
	var output: Array = []
	var code: int = OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"),
		"-s", "res://tests/hub/quit_after_boss.gd", "--", ProjectSettings.globalize_path(PATH)], output, true)
	assert_int(code).override_failure_message(str(output)).is_equal(0)
	# The file itself: reading through SaveGame would also write what waits.
	assert_array(_content()["progress"]["hub"]["trophies"]).is_equal(["gothic_crypt"])
	assert_array(_reload().hub.trophies()).is_equal([&"gothic_crypt"])


func test_a_save_from_before_the_hub_stays_valid() -> void:
	_save.load_progress().character(&"paladin").gain_xp(50)
	var content: Dictionary = _content()
	content["progress"].erase("hub")
	_write(JSON.stringify(content))
	assert_int(_save.status()).is_equal(SaveGame.Status.VALID)
	_assert_first_start(_reload())
	assert_int(_reload().character(&"paladin").total_xp).is_equal(50)
	_reload().hub.defeat_boss(&"gothic_crypt")
	assert_int(_reload().hub.candles()).is_equal(17)
	assert_int(_reload().character(&"paladin").total_xp).is_equal(50)


func test_the_first_save_version_stays_valid() -> void:
	_write('{"version": 1, "level": "%s"}' % LEVEL)
	_assert_first_start(_reload())


@warning_ignore("unused_parameter")
func test_what_is_locked_or_unknown_in_the_save_counts_as_never_chosen(key: String, value: Variant, test_parameters: Array = [
	["hero", "bard"],
	["hero", ""],
	["weapons", {"paladin": "mace"}],
	["weapons", {"paladin": "banana"}],
	["weapons", {"paladin": "staff"}],
	["weapons", {"bard": "sword_and_shield"}],
	["trophies", ["training_hall"]],
]) -> void:
	_save.load_progress().character(&"paladin").gain_xp(50)
	_change_hub(key, value)
	assert_int(_save.status()).is_equal(SaveGame.Status.VALID)
	var loaded: LastingProgress = _reload()
	_assert_first_start(loaded)
	assert_int(loaded.character(&"paladin").total_xp).is_equal(50)
	# It can be played on, and the next write leaves only valid things in the file.
	loaded.hub.defeat_boss(&"bone_chapel")
	assert_int(loaded.last_error).is_equal(OK)
	assert_dict(_content()["progress"]["hub"]).is_equal(
			{"hero": "paladin", "weapons": {}, "trophies": ["bone_chapel"]})


func test_one_wrong_entry_does_not_cost_the_others() -> void:
	_change_hub("weapons", {"bard": "lute", "paladin": "mace", "mage": "staff"})
	_change_hub("trophies", ["training_hall", "bone_chapel", "gothic_crypt", "bone_chapel"])
	_change_hub("hero", "mage")
	var loaded: HubMemory = _reload().hub
	assert_object(loaded.hero).is_same(_mage)
	assert_str(loaded.weapon_of(_mage).id).is_equal("staff")
	assert_str(loaded.weapon_of(_paladin).id).is_equal("sword_and_shield")
	assert_array(loaded.trophies()).is_equal([&"gothic_crypt", &"bone_chapel"])
	assert_int(loaded.candles()).is_equal(22)


@warning_ignore("unused_parameter")
func test_data_of_the_wrong_kind_is_damage_like_anywhere_else(key: String, value: Variant, test_parameters: Array = [
	["hero", null],
	["hero", 3],
	["weapons", []],
	["weapons", {"paladin": 1}],
	["trophies", {}],
	["trophies", "gothic_crypt"],
	["trophies", [1]],
]) -> void:
	_change_hub(key, value)
	assert_int(_save.status()).is_equal(SaveGame.Status.CORRUPT)
	assert_object(_reload()).is_null()


@warning_ignore("unused_parameter")
func test_a_hub_that_is_no_dictionary_is_damage(value: Variant, test_parameters: Array = [[null], ["paladin"], [[]]]) -> void:
	var content: Dictionary = _content()
	content["progress"]["hub"] = value
	_write(JSON.stringify(content))
	assert_int(_save.status()).is_equal(SaveGame.Status.CORRUPT)


func _assert_first_start(progress: LastingProgress) -> void:
	assert_object(progress.hub.hero).is_same(_paladin)
	for hero: CharacterData in LastingProgress.ROSTER.characters:
		assert_object(progress.hub.weapon_of(hero)).is_same(hero.weapons[0])
	assert_array(progress.hub.trophies()).is_empty()
	assert_int(progress.hub.candles()).is_equal(12)


## What the next start of the game would read.
func _reload() -> LastingProgress:
	return SaveGame.new(PATH).load_progress()


func _change_hub(key: String, value: Variant) -> void:
	var content: Dictionary = _content()
	content["progress"]["hub"][key] = value
	_write(JSON.stringify(content))


func _content() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(PATH))


func _write(content: String) -> void:
	var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(content)
	file.close()


func _clean() -> void:
	for path: String in [PATH, TEMPORARY, PATH + ".bak"]:
		if FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path):
			DirAccess.remove_absolute(path)

extends GdUnitTestSuite

const PATH: String = "user://test_game_settings.cfg"


func before_test() -> void:
	_clean()


func after_test() -> void:
	_clean()
	AudioServer.set_bus_mute(0, false)
	AudioServer.set_bus_volume_db(0, 0.0)


func test_defaults() -> void:
	var settings: GameSettings = GameSettings.new(PATH)
	assert_int(settings.volume).is_equal(80)
	assert_bool(settings.fullscreen).is_true()


func test_values_survive_a_restart() -> void:
	var settings: GameSettings = GameSettings.new(PATH)
	settings.volume -= 15
	settings.fullscreen = false
	assert_int(settings.save()).is_equal(OK)
	var restarted: GameSettings = GameSettings.new(PATH)
	assert_int(restarted.volume).is_equal(65)
	assert_bool(restarted.fullscreen).is_false()


func test_volume_stays_between_0_and_100_in_steps_of_5() -> void:
	var settings: GameSettings = GameSettings.new(PATH)
	settings.volume = -5
	assert_int(settings.volume).is_equal(0)
	settings.volume = 105
	assert_int(settings.volume).is_equal(100)
	settings.volume = 63
	assert_int(settings.volume).is_equal(65)


func test_volume_reaches_the_master_bus() -> void:
	var settings: GameSettings = GameSettings.new(PATH)
	settings.volume = 50
	settings.apply_volume()
	assert_float(db_to_linear(AudioServer.get_bus_volume_db(0))).is_equal_approx(0.5, 0.001)
	assert_bool(AudioServer.is_bus_mute(0)).is_false()
	settings.volume = 0
	settings.apply_volume()
	assert_bool(AudioServer.is_bus_mute(0)).is_true()


func test_wrong_types_fall_back_to_defaults() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.set_value("audio", "volume", "loud")
	file.set_value("display", "fullscreen", 3)
	file.save(PATH)
	var settings: GameSettings = GameSettings.new(PATH)
	assert_int(settings.volume).is_equal(80)
	assert_bool(settings.fullscreen).is_true()


func _clean() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)

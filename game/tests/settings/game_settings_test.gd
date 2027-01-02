extends GdUnitTestSuite

const PATH: String = "user://test_game_settings.cfg"


func before_test() -> void:
	_clean()


func after_test() -> void:
	_clean()
	for bus: int in AudioServer.bus_count:
		AudioServer.set_bus_mute(bus, false)
		AudioServer.set_bus_volume_db(bus, 0.0)


func test_defaults() -> void:
	var settings: GameSettings = GameSettings.new(PATH)
	assert_int(settings.volume).is_equal(80)
	assert_int(settings.music).is_equal(100)
	assert_int(settings.effects).is_equal(100)
	assert_bool(settings.fullscreen).is_true()


func test_values_survive_a_restart() -> void:
	var settings: GameSettings = GameSettings.new(PATH)
	settings.volume -= 15
	settings.music = 40
	settings.effects = 0
	settings.fullscreen = false
	assert_int(settings.save()).is_equal(OK)
	var restarted: GameSettings = GameSettings.new(PATH)
	assert_int(restarted.volume).is_equal(65)
	assert_int(restarted.music).is_equal(40)
	assert_int(restarted.effects).is_equal(0)
	assert_bool(restarted.fullscreen).is_false()


func test_volume_stays_between_0_and_100_in_steps_of_5() -> void:
	var settings: GameSettings = GameSettings.new(PATH)
	settings.volume = -5
	assert_int(settings.volume).is_equal(0)
	settings.volume = 105
	assert_int(settings.volume).is_equal(100)
	settings.volume = 63
	assert_int(settings.volume).is_equal(65)
	settings.music = -5
	settings.effects = 105
	assert_array([settings.music, settings.effects]).is_equal([0, 100])
	settings.music = 63
	settings.effects = 62
	assert_array([settings.music, settings.effects]).is_equal([65, 60])


func test_volume_reaches_the_master_bus() -> void:
	var settings: GameSettings = GameSettings.new(PATH)
	settings.volume = 50
	settings.apply_volume()
	assert_float(db_to_linear(AudioServer.get_bus_volume_db(0))).is_equal_approx(0.5, 0.001)
	assert_bool(AudioServer.is_bus_mute(0)).is_false()
	settings.volume = 0
	settings.apply_volume()
	assert_bool(AudioServer.is_bus_mute(0)).is_true()


func test_music_and_effects_only_change_their_own_bus() -> void:
	assert_array([_heard(&"Master"), _heard(&"Music"), _heard(&"Effects")]).is_equal([100, 100, 100])
	var settings: GameSettings = GameSettings.new(PATH)
	settings.music = 0
	settings.effects = 35
	settings.apply_volume()
	assert_array([_heard(&"Master"), _heard(&"Music"), _heard(&"Effects")]).is_equal([80, 0, 35])
	settings.music = 55
	settings.effects = 0
	settings.apply_volume()
	assert_array([_heard(&"Master"), _heard(&"Music"), _heard(&"Effects")]).is_equal([80, 55, 0])


func test_music_and_effects_play_through_the_main_volume() -> void:
	for bus: StringName in [GameSettings.MUSIC_BUS, GameSettings.EFFECTS_BUS]:
		assert_str(AudioServer.get_bus_send(AudioServer.get_bus_index(bus))).is_equal("Master")


func test_old_file_keeps_its_volume_and_gets_full_music_and_effects() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.set_value("audio", "volume", 65)
	file.set_value("display", "fullscreen", false)
	file.save(PATH)
	var settings: GameSettings = GameSettings.new(PATH)
	assert_array([settings.volume, settings.music, settings.effects]).is_equal([65, 100, 100])
	assert_bool(settings.fullscreen).is_false()


func test_wrong_types_fall_back_to_defaults() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.set_value("audio", "volume", "loud")
	file.set_value("audio", "music", "soft")
	file.set_value("audio", "effects", 0.5)
	file.set_value("display", "fullscreen", 3)
	file.save(PATH)
	var settings: GameSettings = GameSettings.new(PATH)
	assert_int(settings.volume).is_equal(80)
	assert_array([settings.music, settings.effects]).is_equal([100, 100])
	assert_bool(settings.fullscreen).is_true()


## Percent, 0 when muted.
func _heard(bus_name: StringName) -> int:
	var bus: int = AudioServer.get_bus_index(bus_name)
	return 0 if AudioServer.is_bus_mute(bus) else roundi(db_to_linear(AudioServer.get_bus_volume_db(bus)) * 100.0)


func _clean() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)

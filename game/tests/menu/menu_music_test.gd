extends GdUnitTestSuite
## Criteria 1 and 2 of docs/specs/009-audio.md in the real menu. Time only moves when a test says so.

const SAVE: String = "user://test_menu_music.json"
const SETTINGS: String = "user://test_menu_music.cfg"
const FRAME: float = 1.0 / 60.0

var _menu: MainMenu
var _music: MenuMusic
var _player: AudioStreamPlayer
var _level_opens: bool = true


func before_test() -> void:
	_level_opens = true
	_clean()


func after_test() -> void:
	_clean()
	for bus: int in AudioServer.bus_count:
		AudioServer.set_bus_mute(bus, false)
		AudioServer.set_bus_volume_db(bus, 0.0)


func test_the_music_reaches_its_full_volume_in_two_seconds() -> void:
	_open()
	assert_bool(_player.playing).is_true()
	assert_float(_player.volume_linear).is_equal_approx(0.0, 0.0001)
	_wait(1.0)
	assert_float(_heard()).is_equal_approx(0.5, 0.01)
	_wait(0.9)
	assert_float(_heard()).is_less(1.0)
	_wait(0.2)
	assert_float(_heard()).is_equal_approx(1.0, 0.0001)
	_wait(5.0)
	assert_float(_heard()).is_equal_approx(1.0, 0.0001)


func test_it_plays_the_agreed_track_on_the_music_bus() -> void:
	_open()
	assert_str(_player.bus).is_equal("Music")
	assert_str(_player.stream.resource_path).is_equal("res://assets/audio/menu/frost_in_the_northern_winter.ogg")
	# A looping track would never end, so there would be no rest.
	assert_bool((_player.stream as AudioStreamOggVorbis).loop).is_false()


func test_it_starts_again_twenty_seconds_after_its_end() -> void:
	_open()
	for round_number: int in 2:
		_wait(3.0)
		_end_track()
		_wait(19.5)
		assert_bool(_player.playing).is_false()
		_wait(1.0)
		assert_bool(_player.playing).is_true()
		_wait(2.1)
		assert_float(_heard()).is_equal_approx(1.0, 0.0001)


@warning_ignore("unused_parameter")
func test_it_fades_through_the_flight_and_is_silent_at_its_end(continued: bool, seconds: float, test_parameters: Array = [
	[false, 5.0], [true, 2.0],
]) -> void:
	if continued:
		SaveGame.new(SAVE).create("res://scenes/main.tscn")
	_open()
	_wait(3.0)
	_launch()
	_wait(seconds / 2.0)
	assert_int(_menu.launch.state).is_equal(LaunchSequence.State.FLYING)
	assert_float(_heard()).is_equal_approx(0.5, 0.02)
	_wait(seconds / 2.0)
	assert_bool(_music.is_sounding() or _player.playing).is_false()
	_wait(30.0)
	assert_bool(_player.playing).is_false()


@warning_ignore("unused_parameter")
func test_a_skipped_flight_silences_it_in_half_a_second(flown: float, test_parameters: Array = [[0.0], [1.0], [4.0]]) -> void:
	_open()
	_wait(3.0)
	_launch()
	_wait(flown)
	_press(KEY_X)
	_wait(0.2)
	assert_bool(_music.is_sounding()).is_true()
	# More presses do not make it slower.
	_press(KEY_X)
	_wait(0.32)
	assert_bool(_music.is_sounding() or _player.playing).is_false()


func test_skipping_just_before_the_end_does_not_make_it_longer() -> void:
	_open()
	_wait(3.0)
	_launch()
	_wait(4.9)
	_press(KEY_X)
	_wait(0.12)
	assert_bool(_music.is_sounding()).is_false()


func test_a_launch_during_the_rest_keeps_it_silent() -> void:
	_open()
	_wait(3.0)
	_end_track()
	_wait(18.0)
	_launch()
	_wait(4.0)
	assert_bool(_player.playing).is_false()


func test_a_launch_before_the_fade_in_ends_still_silences_it() -> void:
	_open()
	_wait(0.5)
	_launch()
	_wait(0.5)
	assert_float(_heard()).is_less(0.25)
	_wait(4.6)
	assert_bool(_player.playing).is_false()


func test_the_track_ending_during_the_flight_does_not_bring_it_back() -> void:
	_open()
	_wait(3.0)
	_launch()
	_wait(1.0)
	_end_track()
	_wait(30.0)
	assert_bool(_player.playing).is_false()


func test_it_comes_back_with_the_menu_when_the_level_cannot_open() -> void:
	_level_opens = false
	_open()
	_wait(3.0)
	_launch()
	_wait(5.55)
	assert_int(_menu.launch.state).is_equal(LaunchSequence.State.IDLE)
	assert_bool(_player.playing).is_true()
	_wait(1.0)
	assert_float(_heard()).is_between(0.4, 0.6)
	_wait(1.1)
	assert_float(_heard()).is_equal_approx(1.0, 0.0001)


func test_it_stops_with_the_menu() -> void:
	_open()
	_wait(3.0)
	remove_child(_menu)
	assert_bool(_player.playing).is_false()


## Part of the full volume, 1 is all of it.
func _heard() -> float:
	return _player.volume_linear / db_to_linear(_music.volume_db)


func _end_track() -> void:
	_player.stop()
	_player.finished.emit()


func _wait(seconds: float) -> void:
	for i: int in roundi(seconds / FRAME):
		_menu._process(FRAME)


func _launch() -> void:
	_press(KEY_ENTER)
	assert_int(_menu.launch.state).is_equal(LaunchSequence.State.FLYING)


func _press(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		get_viewport().push_input(event)


func _open() -> void:
	_menu = auto_free((load("res://scenes/menu/main_menu.tscn") as PackedScene).instantiate())
	_menu.save_path = SAVE
	_menu.settings_path = SETTINGS
	_menu.open_level = func(_level: String) -> bool: return _level_opens
	_menu.apply_window = func() -> void: pass
	add_child(_menu)
	_menu.set_process(false)
	_music = _menu.get_node("Music")
	_player = _music.find_children("*", "AudioStreamPlayer", true, false)[0]
	# A short step before the first picture, and a long one that holds the time of drawing it.
	for delta: float in [FRAME, 0.15]:
		assert_bool(_player.playing).is_false()
		_menu._process(delta)


func _clean() -> void:
	for path: String in [SAVE, SAVE + ".tmp", SETTINGS]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)

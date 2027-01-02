extends GdUnitTestSuite
## Drives the real menu scene with real input events.

const LEVEL: String = "res://scenes/main.tscn"
const SAVE: String = "user://test_main_menu.json"
const SETTINGS: String = "user://test_main_menu.cfg"
const ITEM: Dictionary = MenuModel.Item

var _menu: MainMenu
var _opened: Array[String] = []
var _quits: int = 0
var _window_changes: int = 0
var _old_size: Vector2i


func before_test() -> void:
	_opened.clear()
	_quits = 0
	_window_changes = 0
	# Clicks only reach the buttons in a window of real size.
	_old_size = get_tree().root.size
	get_tree().root.size = Vector2i(1280, 720)
	_clean()


func after_test() -> void:
	get_tree().root.size = _old_size
	_clean()
	for bus: int in AudioServer.bus_count:
		AudioServer.set_bus_mute(bus, false)
		AudioServer.set_bus_volume_db(bus, 0.0)


func test_without_save_four_items_are_visible() -> void:
	_open()
	assert_array(_visible_names()).is_equal(["New Game", "Join Friend  (coming soon)", "Settings", "Quit"])
	assert_int(_menu.screen.selected_item()).is_equal(ITEM.NEW_GAME)


func test_with_save_continue_is_selected() -> void:
	SaveGame.new(SAVE).create(LEVEL)
	_open()
	assert_int(_visible_names().size()).is_equal(5)
	assert_int(_menu.screen.selected_item()).is_equal(ITEM.CONTINUE)


func test_corrupt_save_disables_continue_and_stays_untouched() -> void:
	_write("broken {")
	_open()
	assert_bool(_menu.screen.button(ITEM.CONTINUE).disabled).is_true()
	assert_str(_visible_names()[0]).contains("corrupted save")
	await _click(_menu.screen.button(ITEM.CONTINUE))
	assert_int(_menu.launch.state).is_equal(LaunchSequence.State.IDLE)
	assert_str(FileAccess.get_file_as_string(SAVE)).is_equal("broken {")


@warning_ignore("unused_parameter")
func test_down_key_or_gamepad_visits_every_choice(gamepad: bool, test_parameters: Array = [[false], [true]]) -> void:
	SaveGame.new(SAVE).create(LEVEL)
	_open()
	var visited: Array[int] = []
	for i: int in 4:
		if gamepad:
			_pad(JOY_BUTTON_DPAD_DOWN)
		else:
			_key(KEY_DOWN)
		visited.append(_menu.screen.selected_item())
	assert_array(visited).is_equal([ITEM.NEW_GAME, ITEM.SETTINGS, ITEM.QUIT, ITEM.CONTINUE])


func test_clicking_join_friend_does_nothing() -> void:
	_open()
	_key(KEY_DOWN)
	await _click(_menu.screen.button(ITEM.JOIN_FRIEND))
	assert_int(_menu.screen.selected_item()).is_equal(ITEM.SETTINGS)
	assert_int(_menu.launch.state).is_equal(LaunchSequence.State.IDLE)


func test_new_game_without_save_creates_one_and_flies_five_seconds() -> void:
	_open()
	_key(KEY_ENTER)
	assert_str(SaveGame.new(SAVE).level()).is_equal(LEVEL)
	assert_float(_fly()).is_equal_approx(5.0, 0.1)
	_step(0.6)
	assert_array(_opened).is_equal([LEVEL])


func test_cancelled_overwrite_keeps_the_save() -> void:
	SaveGame.new(SAVE).create(LEVEL)
	var before: PackedByteArray = FileAccess.get_file_as_bytes(SAVE)
	_open()
	_key(KEY_DOWN)
	_key(KEY_ENTER)
	assert_bool(_menu.screen.is_confirming()).is_true()
	assert_str((get_viewport().gui_get_focus_owner() as Button).text).is_equal("Cancel")
	_key(KEY_ENTER)
	assert_bool(_menu.screen.is_confirming()).is_false()
	assert_array(FileAccess.get_file_as_bytes(SAVE)).is_equal(before)
	assert_int(_menu.launch.state).is_equal(LaunchSequence.State.IDLE)


func test_escape_cancels_the_question() -> void:
	SaveGame.new(SAVE).create(LEVEL)
	_open()
	_key(KEY_DOWN)
	_key(KEY_ENTER)
	_key(KEY_ESCAPE)
	assert_bool(_menu.screen.is_confirming()).is_false()
	assert_int(_menu.screen.selected_item()).is_equal(ITEM.NEW_GAME)


func test_confirmed_overwrite_replaces_the_save() -> void:
	_write('{"version": 1, "level": "%s", "old": true}' % LEVEL)
	_open()
	_key(KEY_DOWN)
	_key(KEY_ENTER)
	_key(KEY_DOWN)
	_key(KEY_ENTER)
	assert_int(_menu.launch.state).is_equal(LaunchSequence.State.FLYING)
	assert_str(FileAccess.get_file_as_string(SAVE)).not_contains("old")
	assert_int(SaveGame.new(SAVE).status()).is_equal(SaveGame.Status.VALID)


func test_continue_opens_the_saved_level_after_two_seconds() -> void:
	var saved_level: String = "res://scenes/menu/menu_world.tscn"
	SaveGame.new(SAVE).create(saved_level)
	_open()
	_key(KEY_ENTER)
	assert_float(_fly()).is_equal_approx(2.0, 0.1)
	_step(0.6)
	assert_array(_opened).is_equal([saved_level])


@warning_ignore("unused_parameter")
func test_any_button_skips_the_flight_and_opens_the_level_once(event: InputEvent, test_parameters: Array = [
	[_make_key(KEY_X)], [_make_click(Vector2.ZERO)], [_make_pad(JOY_BUTTON_Y)],
]) -> void:
	_open()
	_key(KEY_ENTER)
	_step(1.0)
	_send(event)
	_step(0.05)
	assert_float(_menu.launch.darkness()).is_greater(0.0)
	_step(1.0)
	_step(1.0)
	assert_array(_opened).is_equal([LEVEL])


func test_ten_fast_presses_start_once() -> void:
	_open()
	for i: int in 10:
		_key(KEY_ENTER)
	for i: int in 10:
		_step(1.0)
	assert_array(_opened).is_equal([LEVEL])


func test_party_shows_players_and_empty_seats() -> void:
	_open()
	assert_int(_menu.party.character_count()).is_equal(1)
	assert_int(_menu.party.empty_seat_count()).is_equal(1)
	_menu.party.set_players(["local", "friend"])
	assert_int(_menu.party.character_count()).is_equal(2)
	assert_int(_menu.party.empty_seat_count()).is_equal(0)


func test_volume_steps_are_kept_after_a_restart() -> void:
	_open()
	_key(KEY_DOWN)
	_key(KEY_ENTER)
	for i: int in 3:
		_key(KEY_LEFT)
	assert_int(_menu.settings.volume).is_equal(65)
	assert_int(GameSettings.new(SETTINGS).volume).is_equal(65)


func test_music_and_effects_have_their_own_slider() -> void:
	_open()
	_key(KEY_DOWN)
	_key(KEY_ENTER)
	_key(KEY_DOWN)
	_key(KEY_LEFT)
	_key(KEY_LEFT)
	assert_array(_volumes(_menu.settings)).is_equal([80, 90, 100])
	assert_float(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Music")))).is_equal_approx(0.9, 0.001)
	_key(KEY_DOWN)
	_key(KEY_LEFT)
	assert_array(_volumes(_menu.settings)).is_equal([80, 90, 95])
	assert_float(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Effects")))).is_equal_approx(0.95, 0.001)
	assert_array(_all_texts()).contains(["Volume: 80%", "Music: 90%", "Effects: 95%"])
	assert_array(_volumes(GameSettings.new(SETTINGS))).is_equal([80, 90, 95])
	# A new menu starts its sliders from the saved values.
	_menu.free()
	_open()
	_key(KEY_DOWN)
	_key(KEY_ENTER)
	_key(KEY_RIGHT)
	assert_array(_volumes(_menu.settings)).is_equal([85, 90, 95])


func test_every_menu_sound_belongs_to_the_effects() -> void:
	_open()
	var players: Array[Node] = _menu.get_node("Audio").find_children("*", "AudioStreamPlayer", true, false)
	assert_int(players.size()).is_greater(0)
	for player: Node in players:
		assert_str((player as AudioStreamPlayer).bus).is_equal("Effects")


func test_fullscreen_switch_is_kept_after_a_restart() -> void:
	_open()
	_key(KEY_DOWN)
	_key(KEY_ENTER)
	for i: int in 3:
		_key(KEY_DOWN)
	_key(KEY_ENTER)
	assert_bool(GameSettings.new(SETTINGS).fullscreen).is_false()
	_key(KEY_ENTER)
	assert_bool(GameSettings.new(SETTINGS).fullscreen).is_true()


func test_quit() -> void:
	_open()
	_key(KEY_UP)
	_key(KEY_ENTER)
	assert_int(_quits).is_equal(1)


func test_failed_save_does_not_launch() -> void:
	_open("user://missing_folder/save.json")
	_key(KEY_ENTER)
	assert_int(_menu.launch.state).is_equal(LaunchSequence.State.IDLE)
	assert_int(_menu.screen.selected_item()).is_equal(ITEM.NEW_GAME)


@warning_ignore("unused_parameter")
func test_every_page_fits_and_leaves_the_characters_free(size: Vector2i, test_parameters: Array = [
	[Vector2i(1280, 720)], [Vector2i(1920, 1080)], [Vector2i(2560, 1080)],
]) -> void:
	_write("broken {")
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = size
	add_child(viewport)
	_open(SAVE, viewport)
	_menu.party.set_players(["local", "friend"])
	var camera: Camera3D = viewport.get_camera_3d()
	var left: float = INF
	for seat: Node in _menu.party.get_children():
		for part: Node in seat.find_children("*", "MeshInstance3D", true, false):
			var box: AABB = (part as MeshInstance3D).global_transform * (part as MeshInstance3D).get_aabb()
			for corner: int in 8:
				left = minf(left, camera.unproject_position(box.get_endpoint(corner)).x)
	for page: String in ["List", "Confirm", "Options"]:
		for other: String in ["List", "Confirm", "Options"]:
			(_menu.screen.get_node("Margin/Column/" + other) as Control).visible = other == page
		await get_tree().process_frame
		await get_tree().process_frame
		for control: Node in _menu.screen.get_node("Margin/Column").find_children("*", "Control", true, false):
			if not (control as Control).is_visible_in_tree() or control is Container:
				continue
			var area: Rect2 = (control as Control).get_global_rect()
			assert_bool(Rect2(Vector2.ZERO, size).encloses(area)).override_failure_message("%s leaves the screen: %s" % [control.name, area]).is_true()
			if control is Button:
				var wide: float = (control as Button).get_combined_minimum_size().x
				assert_float(area.position.x + wide).override_failure_message("%s covers a character" % control.name).is_less(left)


func test_click_chooses_an_item() -> void:
	_open()
	await _click(_menu.screen.button(ITEM.SETTINGS))
	assert_bool((_menu.screen.get_node("Margin/Column/Options") as Control).visible).is_true()


func test_double_click_on_back_does_not_reach_quit() -> void:
	_open()
	await _click(_menu.screen.button(ITEM.SETTINGS))
	var back: Button = _menu.screen.get_node("Margin/Column/Options/Back")
	await get_tree().process_frame
	var at: Vector2 = back.get_global_rect().get_center()
	_send(_make_click(at))
	await get_tree().process_frame
	var second: InputEventMouseButton = _make_click(_menu.screen.button(ITEM.QUIT).get_global_rect().get_center())
	second.double_click = true
	_send(second)
	assert_int(_quits).is_equal(0)
	assert_bool((_menu.screen.get_node("Margin/Column/List") as Control).visible).is_true()


func test_third_fast_click_on_back_does_not_reach_quit() -> void:
	_open()
	await _click(_menu.screen.button(ITEM.SETTINGS))
	await _click(_menu.screen.get_node("Margin/Column/Options/Back"))
	await get_tree().process_frame
	var quit: Button = _menu.screen.button(ITEM.QUIT)
	for double: bool in [true, false]:
		var event: InputEventMouseButton = _make_click(quit.get_global_rect().get_center())
		event.double_click = double
		_send(event)
	assert_int(_quits).is_equal(0)
	# A calm click later still works.
	await get_tree().create_timer(0.7).timeout
	await _click(quit)
	assert_int(_quits).is_equal(1)


func test_gamepad_a_chooses_and_b_goes_back() -> void:
	_open()
	_pad(JOY_BUTTON_DPAD_DOWN)
	_pad(JOY_BUTTON_A)
	var options: Control = _menu.screen.get_node("Margin/Column/Options")
	assert_bool(options.visible).is_true()
	_pad(JOY_BUTTON_B)
	assert_bool(options.visible).is_false()
	assert_int(_menu.screen.selected_item()).is_equal(ITEM.SETTINGS)


@warning_ignore("unused_parameter")
func test_only_triggers_count_as_buttons_during_the_flight(axis: JoyAxis, value: float, skips: bool, test_parameters: Array = [
	[JOY_AXIS_TRIGGER_RIGHT, 1.0, true], [JOY_AXIS_TRIGGER_LEFT, 1.0, true], [JOY_AXIS_TRIGGER_LEFT, 0.1, false], [JOY_AXIS_LEFT_X, 1.0, false],
]) -> void:
	_open()
	_key(KEY_ENTER)
	_step(0.1)
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	get_viewport().push_input(event)
	assert_bool(_menu.launch.state == LaunchSequence.State.FADING).is_equal(skips)


func test_first_level_may_be_a_uid() -> void:
	var id: int = ResourceUID.create_id()
	ResourceUID.add_id(id, LEVEL)
	_open()
	_menu.first_level = ResourceUID.id_to_text(id)
	_key(KEY_ENTER)
	_step(5.1)
	_step(1.0)
	ResourceUID.remove_id(id)
	assert_array(_opened).is_equal([LEVEL])
	assert_str(SaveGame.new(SAVE).level()).is_equal(LEVEL)


func test_menu_comes_back_when_the_level_cannot_open() -> void:
	_open()
	_menu.open_level = func(_level: String) -> bool: return false
	_key(KEY_ENTER)
	_step(5.1)
	_step(1.0)
	_step(0.0)
	assert_int(_menu.launch.state).is_equal(LaunchSequence.State.IDLE)
	assert_float((_menu.get_node("Interface/Fade") as ColorRect).color.a).is_equal(0.0)
	assert_str(_message()).is_equal("The level could not be loaded.")
	# The save exists now, so Continue is offered and works again.
	assert_int(_menu.screen.selected_item()).is_equal(ITEM.CONTINUE)
	_key(KEY_ENTER)
	assert_int(_menu.launch.state).is_equal(LaunchSequence.State.FLYING)


func test_continue_explains_a_save_that_disappeared() -> void:
	SaveGame.new(SAVE).create(LEVEL)
	_open()
	DirAccess.remove_absolute(SAVE)
	_key(KEY_ENTER)
	assert_str(_message()).is_equal("The save could not be loaded.")
	assert_int(_menu.launch.state).is_equal(LaunchSequence.State.IDLE)


func test_only_the_selected_item_is_highlighted() -> void:
	_open()
	var hovered: Button = _menu.screen.button(ITEM.NEW_GAME)
	_key(KEY_DOWN)
	var selected: Button = _menu.screen.button(ITEM.SETTINGS)
	for color: StringName in [&"font_color", &"font_hover_color", &"font_focus_color"]:
		assert_that(selected.get_theme_color(color)).is_equal(MenuScreen.SELECTED)
	assert_that(hovered.get_theme_color(&"font_color")).is_equal(MenuScreen.TEXT)
	assert_that(hovered.get_theme_color(&"font_hover_color")).is_equal(MenuScreen.TEXT)


func test_volume_works_at_once_and_leaves_the_window_alone() -> void:
	_open()
	assert_float(db_to_linear(AudioServer.get_bus_volume_db(0))).is_equal_approx(0.8, 0.001)
	_key(KEY_DOWN)
	_key(KEY_ENTER)
	_key(KEY_LEFT)
	assert_float(db_to_linear(AudioServer.get_bus_volume_db(0))).is_equal_approx(0.75, 0.001)
	assert_int(_window_changes).is_equal(0)
	for i: int in 3:
		_key(KEY_DOWN)
	_key(KEY_ENTER)
	assert_int(_window_changes).is_equal(1)


func test_exactly_one_flame_burns_before_the_selected_item() -> void:
	SaveGame.new(SAVE).create(LEVEL)
	_open()
	for i: int in 5:
		await _assert_one_flame(_menu.screen.button(_menu.screen.selected_item()))
		_key(KEY_DOWN)
	# Continue was visited twice, so New Game is selected now.
	_key(KEY_ENTER)
	for choice: String in ["Confirm/Cancel", "Confirm/Overwrite", "Confirm/Cancel"]:
		await _assert_one_flame(_menu.screen.get_node("Margin/Column/" + choice))
		_key(KEY_DOWN)
	_key(KEY_ESCAPE)
	await _assert_one_flame(_menu.screen.button(ITEM.NEW_GAME))
	_key(KEY_DOWN)
	_key(KEY_ENTER)
	for choice: String in ["Options/VolumeLabel", "Options/MusicLabel", "Options/EffectsLabel", "Options/Fullscreen", "Options/Back", "Options/VolumeLabel"]:
		await _assert_one_flame(_menu.screen.get_node("Margin/Column/" + choice))
		_key(KEY_DOWN)


func test_every_text_is_the_agreed_english_one() -> void:
	_write("broken {")
	_open()
	var texts: Array[String] = _all_texts()
	assert_array(texts).contains_exactly_in_any_order(["Dungeon Crawler", "Continue  (corrupted save)", "New Game",
		"Join Friend  (coming soon)", "Settings", "Quit", "Start a new game?\nYour current save will be lost.", "Cancel", "New Game", "Back"])
	_key(KEY_DOWN)
	_key(KEY_ENTER)
	assert_array(_all_texts()).contains(["Volume: 80%", "Music: 100%", "Effects: 100%", "Fullscreen: On"])
	for i: int in 3:
		_key(KEY_DOWN)
	_key(KEY_ENTER)
	assert_array(_all_texts()).contains(["Fullscreen: Off"])


@warning_ignore("unused_parameter")
func test_title_stays_on_the_pixel_grid_of_its_font(size: Vector2i, font_size: int, test_parameters: Array = [
	[Vector2i(1280, 720), 84], [Vector2i(1920, 1080), 126], [Vector2i(2560, 1080), 126],
]) -> void:
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = size
	add_child(viewport)
	_open(SAVE, viewport)
	var title: CarvedTitle = _menu.screen.get_node("Margin/Column/Title")
	assert_int(title.font_size()).is_equal(font_size)
	assert_int(title.font_size() % CarvedTitle.GRID).is_equal(0)


func test_error_messages_are_english() -> void:
	_open("user://missing_folder/save.json")
	_key(KEY_ENTER)
	assert_str(_message()).is_equal("Saving failed.")
	_menu.settings = GameSettings.new("user://missing_folder/settings.cfg")
	_menu._save_settings()
	assert_str(_message()).is_equal("The settings could not be saved.")


@warning_ignore("unused_parameter")
func test_launch_carries_the_camera_through_the_gate(continued: bool, test_parameters: Array = [[false], [true]]) -> void:
	if continued:
		SaveGame.new(SAVE).create(LEVEL)
	_open()
	var camera: Camera3D = _menu.get_node("World/Camera")
	await _draw_frame()
	assert_float(camera.global_position.distance_to(MenuCamera.PLACES[0])).is_less(0.5)
	_key(KEY_ENTER)
	assert_float(_fly()).is_equal_approx(_menu.continue_flight if continued else _menu.new_game_flight, 0.1)
	# The camera moves itself, after the menu told it how far the flight is.
	await _draw_frame()
	var gate: Vector3 = camera.global_position - MenuBackdrop.CATHEDRAL
	assert_float(gate.z).is_less(-3.0)
	assert_float(absf(gate.x)).is_less(3.0)
	assert_float(gate.y).is_between(0.0, 10.0)


func test_picture_is_clear_in_flight_and_black_after_the_fade() -> void:
	_open()
	var fade: ColorRect = _menu.get_node("Interface/Fade")
	_key(KEY_ENTER)
	_step(2.5)
	assert_float(fade.color.a).is_equal(0.0)
	_step(2.5)
	_step(0.25)
	assert_float(fade.color.a).is_between(0.3, 0.7)
	_step(0.3)
	assert_array(_opened).is_equal([LEVEL])
	assert_that(fade.color).is_equal(Color.BLACK)
	assert_float(fade.modulate.a * fade.self_modulate.a).is_equal(1.0)
	assert_bool(fade.is_visible_in_tree()).is_true()
	assert_bool(fade.get_global_rect().encloses(fade.get_viewport_rect())).is_true()


func test_flame_is_painted_solid_by_its_shader() -> void:
	_open()
	var flames: Array[Node] = _menu.screen.find_children("*", "MenuFlame", true, false)
	assert_array(flames).is_not_empty()
	for node: Node in flames:
		var flame: MenuFlame = node
		assert_float(flame.color.a * flame.modulate.a * flame.self_modulate.a).is_equal(1.0)
		# The shader multiplies its own colors with this one, so a dark one hides the flame too.
		assert_float(flame.color.get_luminance()).is_greater(0.9)
		var material: ShaderMaterial = flame.material as ShaderMaterial
		assert_object(material).is_not_null()
		if material == null:
			continue
		assert_str(material.shader.resource_path).is_equal("res://src/menu/menu_flame.gdshader")
		assert_that(material.get_shader_parameter(&"texels")).is_equal(Vector2(MenuFlame.TEXELS))


func _draw_frame() -> void:
	# The signal comes before the nodes are processed, so the second one proves that they were.
	await get_tree().process_frame
	await get_tree().process_frame


func _all_texts() -> Array[String]:
	var texts: Array[String] = []
	for control: Node in _menu.screen.find_children("*", "Control", true, false):
		if &"text" in control and not str(control.get(&"text")).is_empty():
			texts.append(str(control.get(&"text")))
	return texts


func _assert_one_flame(item: Control) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var burning: Array[Node] = _menu.screen.find_children("*", "MenuFlame", true, false).filter(
		func(flame: Node) -> bool: return (flame as Control).is_visible_in_tree())
	assert_int(burning.size()).is_equal(1)
	var flame_area: Rect2 = (burning[0] as Control).get_global_rect()
	var item_area: Rect2 = item.get_global_rect()
	assert_float(flame_area.position.x).is_greater_equal(0.0)
	assert_float(flame_area.end.x).is_less(item_area.position.x)
	assert_float(flame_area.get_center().y).override_failure_message("flame is not at %s" % item.name).is_equal_approx(item_area.get_center().y, 1.0)


func _volumes(settings: GameSettings) -> Array[int]:
	return [settings.volume, settings.music, settings.effects]


func _message() -> String:
	return (_menu.screen.get_node("Margin/Column/Message") as Label).text


func _open(save_path: String = SAVE, parent: Node = self) -> void:
	_menu = auto_free((load("res://scenes/menu/main_menu.tscn") as PackedScene).instantiate())
	_menu.save_path = save_path
	_menu.settings_path = SETTINGS
	_menu.open_level = func(level: String) -> void: _opened.append(level)
	_menu.quit_game = func() -> void: _quits += 1
	if &"apply_window" in _menu:
		_menu.set(&"apply_window", func() -> void: _window_changes += 1)
	parent.add_child(_menu)
	# Time only moves when a test says so.
	_menu.set_process(false)


func _step(seconds: float) -> void:
	_menu._process(seconds)


func _fly() -> float:
	var flown: float = 0.0
	while _menu.launch.state == LaunchSequence.State.FLYING and flown < 20.0:
		_step(1.0 / 60.0)
		flown += 1.0 / 60.0
	return flown


func _visible_names() -> Array[String]:
	var names: Array[String] = []
	for button: Node in _menu.screen.get_node("Margin/Column/List").get_children():
		if (button as Button).is_visible_in_tree():
			names.append((button as Button).text)
	return names


func _send(event: InputEvent) -> void:
	get_viewport().push_input(event)
	var release: InputEvent = event.duplicate()
	release.set(&"pressed", false)
	get_viewport().push_input(release)


func _key(code: Key) -> void:
	_send(_make_key(code))


func _pad(index: JoyButton) -> void:
	_send(_make_pad(index))


func _click(button: Button) -> void:
	await get_tree().process_frame
	_send(_make_click(button.get_global_rect().get_center()))


func _make_key(code: Key) -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	return event


func _make_pad(index: JoyButton) -> InputEventJoypadButton:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = index
	event.pressed = true
	return event


func _make_click(at: Vector2) -> InputEventMouseButton:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	event.position = at
	event.global_position = at
	event.pressed = true
	return event


func _write(content: String) -> void:
	var file: FileAccess = FileAccess.open(SAVE, FileAccess.WRITE)
	file.store_string(content)
	file.close()


func _clean() -> void:
	for path: String in [SAVE, SAVE + ".tmp", SETTINGS]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)

extends GdUnitTestSuite
## The controls table of docs/specs/005-combat.md.

const KEYS: Dictionary[StringName, Key] = {
	&"move_forward": KEY_W, &"move_back": KEY_S, &"move_left": KEY_A, &"move_right": KEY_D,
	&"attack_heavy": KEY_E, &"parry": KEY_F, &"roll": KEY_SPACE, &"sprint": KEY_SHIFT,
	&"lock_on": KEY_Q, &"game_menu": KEY_ESCAPE, &"interact": KEY_R,
}
const MOUSE: Dictionary[StringName, MouseButton] = {
	&"attack_light": MOUSE_BUTTON_LEFT, &"block": MOUSE_BUTTON_RIGHT, &"lock_on": MOUSE_BUTTON_MIDDLE,
}
const PAD: Dictionary[StringName, JoyButton] = {
	&"attack_light": JOY_BUTTON_RIGHT_SHOULDER, &"block": JOY_BUTTON_LEFT_SHOULDER, &"roll": JOY_BUTTON_B,
	&"sprint": JOY_BUTTON_LEFT_STICK, &"lock_on": JOY_BUTTON_RIGHT_STICK, &"game_menu": JOY_BUTTON_START,
	&"interact": JOY_BUTTON_A,
}
## Axis and direction.
const AXES: Dictionary[StringName, Vector2i] = {
	&"move_forward": Vector2i(JOY_AXIS_LEFT_Y, -1), &"move_back": Vector2i(JOY_AXIS_LEFT_Y, 1),
	&"move_left": Vector2i(JOY_AXIS_LEFT_X, -1), &"move_right": Vector2i(JOY_AXIS_LEFT_X, 1),
	&"look_up": Vector2i(JOY_AXIS_RIGHT_Y, -1), &"look_down": Vector2i(JOY_AXIS_RIGHT_Y, 1),
	&"look_left": Vector2i(JOY_AXIS_RIGHT_X, -1), &"look_right": Vector2i(JOY_AXIS_RIGHT_X, 1),
	&"attack_heavy": Vector2i(JOY_AXIS_TRIGGER_RIGHT, 1), &"parry": Vector2i(JOY_AXIS_TRIGGER_LEFT, 1),
}


## The game's own actions that this event triggers.
func _actions(event: InputEvent) -> Array[StringName]:
	var found: Array[StringName] = []
	for action: StringName in InputMap.get_actions():
		if not action.begins_with("ui_") and event.is_action_pressed(action):
			found.append(action)
	return found


func test_keys() -> void:
	for action: StringName in KEYS:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = KEYS[action]
		event.pressed = true
		assert_array(_actions(event)).is_equal([action])


func test_moving_works_while_sprinting() -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = KEY_W
	event.shift_pressed = true
	event.pressed = true
	assert_array(_actions(event)).is_equal([&"move_forward"])


func test_mouse_buttons() -> void:
	for action: StringName in MOUSE:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE[action]
		event.pressed = true
		assert_array(_actions(event)).is_equal([action])


func test_pad_buttons() -> void:
	for action: StringName in PAD:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = PAD[action]
		event.pressed = true
		assert_array(_actions(event)).is_equal([action])


func test_sticks_and_triggers() -> void:
	for action: StringName in AXES:
		var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
		event.axis = AXES[action].x as JoyAxis
		event.axis_value = AXES[action].y
		assert_array(_actions(event)).is_equal([action])

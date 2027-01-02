class_name MenuScreen
extends Control
## The menu itself: item list, overwrite question and settings. It decides nothing about the
## game, it only reports what the player chose.

signal continue_chosen
signal new_game_confirmed
signal volume_changed
signal fullscreen_changed
signal quit_chosen
signal selection_moved
signal item_pressed

const TEXT_FONT: FontFile = preload("res://assets/fonts/jersey10/Jersey10-Regular.ttf")
## The font is only sharp at whole multiples of this size.
const TEXT_GRID: float = 56.0 / 3.0
const NAMES: Dictionary[MenuModel.Item, String] = {
	MenuModel.Item.CONTINUE: "Continue",
	MenuModel.Item.NEW_GAME: "New Game",
	MenuModel.Item.JOIN_FRIEND: "Join Friend",
	MenuModel.Item.SETTINGS: "Settings",
	MenuModel.Item.QUIT: "Quit",
}
const TEXT: Color = Color("b9b4a8")
const SELECTED: Color = Color("ffb35c")
const BUTTON_COLORS: Array[StringName] = [&"font_color", &"font_hover_color", &"font_focus_color", &"font_pressed_color", &"font_hover_pressed_color"]
const DISABLED: Color = Color("6a6c76")
## A double click must not hit whatever appears under the mouse on the next page.
const DOUBLE_CLICK_MS: int = 600

var _status: SaveGame.Status = SaveGame.Status.NONE
var _settings: GameSettings
var _slider: StyleBoxFlat = _bar(Color("4a4d5e"))
var _filled: StyleBoxFlat = _bar(Color("b9b4a8"))
var _filled_selected: StyleBoxFlat = _bar(SELECTED)
var _buttons: Dictionary[MenuModel.Item, Button] = {}
var _quiet: bool = true
var _page_opened: int = 0
var _swallowing: bool = false
var _fade: Tween
var _flame: MenuFlame = MenuFlame.new()

@onready var _margin: MarginContainer = $Margin
@onready var _title: CarvedTitle = $Margin/Column/Title
@onready var _list: VBoxContainer = $Margin/Column/List
@onready var _confirm: VBoxContainer = $Margin/Column/Confirm
@onready var _cancel: Button = $Margin/Column/Confirm/Cancel
@onready var _overwrite: Button = $Margin/Column/Confirm/Overwrite
@onready var _options: VBoxContainer = $Margin/Column/Options
@onready var _volume: HSlider = $Margin/Column/Options/Volume
@onready var _volume_label: Label = $Margin/Column/Options/VolumeLabel
@onready var _music: HSlider = $Margin/Column/Options/Music
@onready var _music_label: Label = $Margin/Column/Options/MusicLabel
@onready var _effects: HSlider = $Margin/Column/Options/Effects
@onready var _effects_label: Label = $Margin/Column/Options/EffectsLabel
## Every slider has its name on a label above it.
@onready var _labels: Dictionary[HSlider, Label] = {_volume: _volume_label, _music: _music_label, _effects: _effects_label}
@onready var _fullscreen: Button = $Margin/Column/Options/Fullscreen
@onready var _back: Button = $Margin/Column/Options/Back
@onready var _message: Label = $Margin/Column/Message


func _ready() -> void:
	theme = _build_theme()
	add_child(_flame)
	_cancel.pressed.connect(show_list.bind(MenuModel.Item.NEW_GAME))
	_overwrite.pressed.connect(func() -> void: new_game_confirmed.emit())
	for slider: HSlider in _labels:
		slider.value_changed.connect(_on_volume_changed.unbind(1))
	_fullscreen.pressed.connect(_on_fullscreen_pressed)
	_back.pressed.connect(show_list.bind(MenuModel.Item.SETTINGS))
	for control: Control in [_cancel, _overwrite, _volume, _music, _effects, _fullscreen, _back]:
		_watch(control)
	_link([_cancel, _overwrite])
	_link([_volume, _music, _effects, _fullscreen, _back])
	resized.connect(_fit)
	_fit()


func _input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or not click.pressed:
		return
	if Time.get_ticks_msec() - _page_opened > DOUBLE_CLICK_MS:
		_swallowing = false
	elif click.double_click or _swallowing:
		# A third fast click arrives without the double click mark.
		_swallowing = true
		_page_opened = Time.get_ticks_msec()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel"):
		return
	if _confirm.visible:
		show_list(MenuModel.Item.NEW_GAME)
	elif _options.visible:
		show_list(MenuModel.Item.SETTINGS)


func setup(status: SaveGame.Status, settings: GameSettings) -> void:
	_status = status
	_settings = settings
	if _fade != null:
		_fade.kill()
	modulate.a = 1.0
	for button: Button in _buttons.values():
		_list.remove_child(button)
		button.queue_free()
	_buttons.clear()
	for item: MenuModel.Item in MenuModel.items(status):
		_buttons[item] = _item_button(item)
	for item: MenuModel.Item in _buttons:
		if MenuModel.is_enabled(item, status):
			_set_neighbors(_buttons[item], _buttons[MenuModel.step(item, -1, status)], _buttons[MenuModel.step(item, 1, status)])
	show_list(MenuModel.default_item(status))


func show_list(selected: MenuModel.Item) -> void:
	_show_only(_list, _buttons[selected])


func show_message(text: String) -> void:
	_message.text = text


func selected_item() -> MenuModel.Item:
	for item: MenuModel.Item in _buttons:
		if _buttons[item].has_focus():
			return item
	return MenuModel.Item.JOIN_FRIEND


func button(item: MenuModel.Item) -> Button:
	return _buttons.get(item)


func is_confirming() -> bool:
	return _confirm.visible


## MainMenu swallows all input during the launch, so hiding is enough. setup() brings it back.
func fade_out() -> void:
	_fade = create_tween()
	_fade.tween_property(self, ^"modulate:a", 0.0, 0.35)


func _item_button(item: MenuModel.Item) -> Button:
	var result: Button = Button.new()
	result.text = NAMES[item]
	result.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_list.add_child(result)
	if MenuModel.is_enabled(item, _status):
		_watch(result)
		result.pressed.connect(_choose.bind(item))
	else:
		result.text += "  (corrupted save)" if item == MenuModel.Item.CONTINUE else "  (coming soon)"
		result.disabled = true
		result.focus_mode = Control.FOCUS_NONE
	return result


func _choose(item: MenuModel.Item) -> void:
	show_message("")
	match item:
		MenuModel.Item.CONTINUE:
			continue_chosen.emit()
		MenuModel.Item.NEW_GAME:
			if _status == SaveGame.Status.NONE:
				new_game_confirmed.emit()
			else:
				_show_only(_confirm, _cancel)
		MenuModel.Item.SETTINGS:
			_volume.set_value_no_signal(_settings.volume)
			_music.set_value_no_signal(_settings.music)
			_effects.set_value_no_signal(_settings.effects)
			_refresh_settings()
			_show_only(_options, _volume)
		MenuModel.Item.QUIT:
			quit_chosen.emit()


func _show_only(page: Control, focus: Control) -> void:
	for other: Control in [_list, _confirm, _options]:
		other.visible = other == page
	_page_opened = Time.get_ticks_msec()
	_swallowing = false
	_quiet = true
	focus.grab_focus()
	_quiet = false


func _on_volume_changed() -> void:
	_settings.volume = roundi(_volume.value)
	_settings.music = roundi(_music.value)
	_settings.effects = roundi(_effects.value)
	_refresh_settings()
	volume_changed.emit()
	selection_moved.emit()


func _on_fullscreen_pressed() -> void:
	_settings.fullscreen = not _settings.fullscreen
	_refresh_settings()
	fullscreen_changed.emit()


func _refresh_settings() -> void:
	_volume_label.text = "Volume: %d%%" % _settings.volume
	_music_label.text = "Music: %d%%" % _settings.music
	_effects_label.text = "Effects: %d%%" % _settings.effects
	_fullscreen.text = "Fullscreen: %s" % ("On" if _settings.fullscreen else "Off")


## Hovering selects too, so mouse, keyboard and gamepad share one highlight.
func _watch(control: Control) -> void:
	control.focus_entered.connect(_on_focus_entered)
	control.focus_entered.connect(_highlight.bind(control, true))
	control.focus_exited.connect(_highlight.bind(control, false))
	control.mouse_entered.connect(func() -> void:
		if control.focus_mode != Control.FOCUS_NONE and not control.has_focus():
			control.grab_focus())
	if control is BaseButton:
		(control as BaseButton).pressed.connect(func() -> void: item_pressed.emit())


## Only the selected item lights up, also when the mouse rests on another one.
func _highlight(control: Control, on: bool) -> void:
	var slider: HSlider = control as HSlider
	var named: Control = _labels[slider] if slider != null else control
	if on:
		_flame.mark(named)
	else:
		_flame.unmark(named)
	if slider != null:
		named.add_theme_color_override(&"font_color", SELECTED if on else TEXT)
		slider.add_theme_stylebox_override(&"grabber_area", _filled_selected if on else _filled)
		slider.add_theme_stylebox_override(&"grabber_area_highlight", _filled_selected if on else _filled)
		return
	for color: StringName in BUTTON_COLORS:
		control.add_theme_color_override(color, SELECTED if on else TEXT)


func _on_focus_entered() -> void:
	if not _quiet:
		selection_moved.emit()


func _link(controls: Array[Control]) -> void:
	for i: int in controls.size():
		_set_neighbors(controls[i], controls[i - 1], controls[(i + 1) % controls.size()])


func _set_neighbors(control: Control, above: Control, below: Control) -> void:
	control.focus_neighbor_top = control.get_path_to(above)
	control.focus_previous = control.focus_neighbor_top
	control.focus_neighbor_bottom = control.get_path_to(below)
	control.focus_next = control.focus_neighbor_bottom


## Picks the largest whole font multiple that fits the window.
func _fit() -> void:
	var unit: int = maxi(floori(minf(size.y / 360.0, size.x / 640.0) + 0.01), 1)
	theme.default_font_size = roundi(TEXT_GRID * unit)
	_title.fit(unit)
	_flame.fit(unit)
	_message.add_theme_font_size_override(&"font_size", roundi(TEXT_GRID * unit))
	_margin.add_theme_constant_override(&"margin_left", 22 * unit)
	_margin.add_theme_constant_override(&"margin_top", 20 * unit)
	_margin.add_theme_constant_override(&"margin_bottom", 22 * unit)
	for slider: HSlider in _labels:
		slider.custom_minimum_size = Vector2(120, 14) * unit
	for box: StyleBoxFlat in [_slider, _filled, _filled_selected]:
		box.content_margin_top = 2.0 * unit
		box.content_margin_bottom = 2.0 * unit


func _build_theme() -> Theme:
	var result: Theme = Theme.new()
	result.default_font = TEXT_FONT
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus", &"hover_pressed"]:
		result.set_stylebox(state, &"Button", StyleBoxEmpty.new())
	result.set_color(&"font_disabled_color", &"Button", DISABLED)
	for color: StringName in BUTTON_COLORS:
		result.set_color(color, &"Button", TEXT)
	result.set_color(&"font_color", &"Label", TEXT)
	for type: StringName in [&"Button", &"Label"]:
		result.set_color(&"font_outline_color", type, Color(0.02, 0.02, 0.04, 0.9))
		result.set_constant(&"outline_size", type, 6)
	result.set_stylebox(&"slider", &"HSlider", _slider)
	result.set_stylebox(&"grabber_area", &"HSlider", _filled)
	result.set_stylebox(&"grabber_area_highlight", &"HSlider", _filled)
	result.set_stylebox(&"focus", &"HSlider", StyleBoxEmpty.new())
	var none: ImageTexture = ImageTexture.create_from_image(Image.create_empty(1, 1, false, Image.FORMAT_RGBA8))
	for icon: StringName in [&"grabber", &"grabber_highlight", &"grabber_disabled"]:
		result.set_icon(icon, &"HSlider", none)
	return result


func _bar(color: Color) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = color
	return box

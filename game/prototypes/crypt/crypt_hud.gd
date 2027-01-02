class_name CryptHud
extends CanvasLayer
## Health, stamina, flasks, boss bar and the big end messages.

## Blackletter, only for big short words. Sharp at multiples of TITLE_GRID.
const TITLE_FONT: FontFile = preload("res://assets/fonts/jacquard12/Jacquard12-Regular.ttf")
## Everything that must be read quickly. Sharp at multiples of TEXT_GRID.
const TEXT_FONT: FontFile = preload("res://assets/fonts/jersey10/Jersey10-Regular.ttf")
const TITLE_GRID: int = 21
const TEXT_GRID: float = 56.0 / 3.0

var _bars: Dictionary[StringName, ColorRect] = {}
var _ghosts: Dictionary[StringName, ColorRect] = {}
var _widths: Dictionary[StringName, float] = {}
var _flasks: Label
var _boss_box: Control
var _message: Label
var _hint: Label
var _hint_fade: Tween
var _shade: ColorRect
var _lock_mark: ColorRect


func _ready() -> void:
	_add_vignette()
	_bar(self, &"health", Vector2(48, 40), Vector2(360, 16), Color("8f1d1d"))
	_bar(self, &"stamina", Vector2(48, 64), Vector2(300, 11), Color("4f7a3a"))
	_flasks = _label(TEXT_FONT, roundi(TEXT_GRID * 2.0), Color("e0a24a"))
	_flasks.position = Vector2(48, 78)
	add_child(_flasks)
	_boss_box = Control.new()
	_boss_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_boss_box.visible = false
	add_child(_boss_box)
	var title: Label = _label(TITLE_FONT, TITLE_GRID * 2, Color("d8cdb8"))
	title.text = "Kriptaőr"
	title.position = Vector2(-340, -126)
	_boss_box.add_child(title)
	_bar(_boss_box, &"boss", Vector2(-340, -74), Vector2(680, 13), Color("8f1d1d"))
	_shade = ColorRect.new()
	_shade.color = Color(0, 0, 0, 0)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	_message = _label(TITLE_FONT, TITLE_GRID * 6, Color.WHITE)
	_message.set_anchors_preset(Control.PRESET_FULL_RECT)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_message.modulate.a = 0.0
	add_child(_message)
	_hint = _label(TEXT_FONT, roundi(TEXT_GRID), Color("b8ae9c"))
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.offset_top = -40
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.text = "WASD mozgás · Shift futás · Space gurulás · bal egér ütés · jobb egér nehéz ütés · Q célzás · E gyógyital · T látvány · R újra · Esc egér"
	add_child(_hint)
	_lock_mark = ColorRect.new()
	_lock_mark.color = Color("f0e6d0")
	_lock_mark.size = Vector2(12, 12)
	_lock_mark.pivot_offset = _lock_mark.size * 0.5
	_lock_mark.rotation = PI / 4.0
	_lock_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lock_mark.visible = false
	add_child(_lock_mark)


func _process(delta: float) -> void:
	for bar: StringName in _ghosts:
		_ghosts[bar].size.x = lerpf(_ghosts[bar].size.x, _bars[bar].size.x, 1.0 - exp(-3.0 * delta))


func set_bar(bar: StringName, current: float, maximum: float) -> void:
	_bars[bar].size.x = _widths[bar] * clampf(current / maximum, 0.0, 1.0)


func set_flasks(left: int) -> void:
	_flasks.text = "Gyógyital: %d" % left


func show_boss(visible_now: bool) -> void:
	_boss_box.visible = visible_now


func mark_target(camera: Camera3D, target: CryptFighter) -> void:
	_lock_mark.visible = target != null and not camera.is_position_behind(target.global_position)
	if _lock_mark.visible:
		_lock_mark.position = camera.unproject_position(target.rig.joints[&"spine"].global_position + Vector3.UP * 0.2) - _lock_mark.size * 0.5


func announce(text: String, color: Color) -> void:
	_message.text = text
	_message.add_theme_color_override("font_color", color)
	_hint.text = "R újrakezdés"
	if _hint_fade != null:
		_hint_fade.kill()
	_hint.modulate.a = 1.0
	move_child(_hint, -1)
	var tween: Tween = create_tween().set_parallel().set_ignore_time_scale()
	tween.tween_property(_shade, "color:a", 0.6, 1.6)
	tween.tween_property(_message, "modulate:a", 1.0, 1.6)


func fade_hint() -> void:
	_hint_fade = create_tween()
	_hint_fade.tween_property(_hint, "modulate:a", 0.0, 3.0).set_delay(20.0)


func _bar(parent: Node, bar: StringName, at: Vector2, size: Vector2, color: Color) -> void:
	for layer: int in 3:
		var rect: ColorRect = ColorRect.new()
		rect.position = at - Vector2.ONE * 2.0 if layer == 0 else at
		rect.size = size + Vector2.ONE * 4.0 if layer == 0 else size
		rect.color = [Color(0.03, 0.025, 0.02, 0.85), Color("c9a24a"), color][layer]
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(rect)
		if layer == 1:
			_ghosts[bar] = rect
		elif layer == 2:
			_bars[bar] = rect
	_widths[bar] = size.x


func _label(font: FontFile, size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("outline_size", 5)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _add_vignette() -> void:
	var shader: Shader = Shader.new()
	shader.code = "shader_type canvas_item;
void fragment() {
	float edge = smoothstep(0.35, 0.95, distance(UV, vec2(0.5)) * 1.25);
	COLOR = vec4(0.0, 0.0, 0.01, edge * 0.75);
}"
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	var rect: ColorRect = ColorRect.new()
	rect.material = material
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)

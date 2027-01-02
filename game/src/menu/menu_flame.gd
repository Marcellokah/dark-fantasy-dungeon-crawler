class_name MenuFlame
extends ColorRect
## Small pixel flame that burns in front of the selected menu item.

const TEXELS: Vector2i = Vector2i(9, 14)
## Free space between the flame and the text, in texels.
const GAP: int = 3

var _target: Control


func _init() -> void:
	color = Color.WHITE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var flame: ShaderMaterial = ShaderMaterial.new()
	flame.shader = preload("res://src/menu/menu_flame.gdshader")
	flame.set_shader_parameter(&"texels", Vector2(TEXELS))
	material = flame


func _process(_delta: float) -> void:
	# Containers move the items after the selection changed, so follow every frame.
	_follow()


## One flame texel covers unit screen pixels.
func fit(unit: int) -> void:
	size = Vector2(TEXELS * unit)
	_follow()


func mark(target: Control) -> void:
	_target = target
	_follow()


## Goes out, unless it already burns in front of something else.
func unmark(target: Control) -> void:
	if _target == target:
		_target = null
		_follow()


func _follow() -> void:
	visible = is_instance_valid(_target) and _target.is_visible_in_tree()
	if not visible:
		return
	var texel: float = size.x / TEXELS.x
	var area: Rect2 = _target.get_global_rect()
	global_position = Vector2(area.position.x - size.x - GAP * texel, area.get_center().y - size.y * 0.5).round()

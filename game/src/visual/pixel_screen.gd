class_name PixelScreen
extends CanvasLayer
## Turns the 3D picture into coarse pixels. Text belongs on a higher layer to stay sharp.

## Visible pixel rows the picture should have, as close as whole screen pixels allow.
@export var rows: int = 360

var _material: ShaderMaterial = ShaderMaterial.new()


static func block_size(screen_height: int, wanted_rows: int) -> int:
	return maxi(roundi(float(screen_height) / maxi(wanted_rows, 1)), 1)


func _ready() -> void:
	layer = 0
	_material.shader = preload("res://src/visual/pixel_screen.gdshader")
	var cover: ColorRect = ColorRect.new()
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.material = _material
	add_child(cover)
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	_material.set_shader_parameter(&"block", float(block_size(int(get_viewport().get_visible_rect().size.y), rows)))

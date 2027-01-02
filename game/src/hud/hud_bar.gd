class_name HudBar
extends Control
## One bar in a mossy stone frame. All measures are in HUD pixels; the node grows to screen pixels by
## itself. It only draws what it is told.

@export var look: HudLook
## The height of the inside.
@export_range(1, 40) var thickness: int = 6
@export var tones: StringName = &"health"

## The length of the inside.
var length: int = 0:
	set(value):
		if value != length:
			length = value
			_repaint()
## How much of it is filled, from the left.
var filled: int = 0:
	set(value):
		filled = value
		queue_redraw()
## The lost part lies between filled and this.
var lost_until: int = 0:
	set(value):
		lost_until = value
		queue_redraw()
## Screen pixels for one HUD pixel.
var pixel: int = 1:
	set(value):
		pixel = value
		_resize()

var _frame: Texture2D = null
var _filling: Texture2D = null
var _lost: Texture2D = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	get_viewport().size_changed.connect(_fit)
	_repaint()
	_fit()


## With the frame, in HUD pixels.
func outer_size() -> Vector2i:
	return Vector2i(length, thickness) + Vector2i.ONE * HudStone.BORDER * 2


func _fit() -> void:
	pixel = HudScale.pixel(int(get_viewport().get_visible_rect().size.y))


func _repaint() -> void:
	if not is_node_ready() or length <= 0:
		return
	var stone: HudStone = HudStone.new(look)
	var inside: Vector2i = Vector2i(length, thickness)
	_frame = stone.frame(inside)
	_filling = stone.filling(look.get(tones), inside)
	_lost = stone.filling(look.lost, inside)
	_resize()


func _resize() -> void:
	custom_minimum_size = outer_size() * pixel
	size = custom_minimum_size
	queue_redraw()


func _draw() -> void:
	if _frame == null:
		return
	# Off the grid of the screen the pixels would be cut differently.
	draw_set_transform(global_position.round() - global_position)
	draw_texture_rect(_frame, Rect2(Vector2.ZERO, outer_size() * pixel), false)
	_draw_part(_filling, 0, filled)
	_draw_part(_lost, filled, lost_until)


func _draw_part(texture: Texture2D, from: int, until: int) -> void:
	from = clampi(from, 0, length)
	until = clampi(until, 0, length)
	if until <= from:
		return
	var part: Rect2i = Rect2i(from, 0, until - from, thickness)
	var at: Vector2i = part.position + Vector2i.ONE * HudStone.BORDER
	draw_texture_rect_region(texture, Rect2(at * pixel, part.size * pixel), part)

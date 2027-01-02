class_name HudBar
extends Control
## One bar in a mossy stone frame. All measures are in HUD pixels; the node grows to screen pixels by
## itself. It only draws what it is told.

@export var look: HudLook:
	set(value):
		look = value
		_repaint()
## The height of the inside.
@export_range(1, 40) var thickness: int = 6:
	set(value):
		thickness = value
		_repaint()
@export var tones: StringName = &"health":
	set(value):
		tones = value
		_repaint()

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
## The lost part fades out on its own.
var lost_opacity: float = 1.0:
	set(value):
		lost_opacity = value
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
	_repaint()


func _enter_tree() -> void:
	get_viewport().size_changed.connect(_fit)
	_fit()


func _exit_tree() -> void:
	get_viewport().size_changed.disconnect(_fit)


## With the frame, in HUD pixels.
func outer_size() -> Vector2i:
	return Vector2i(length, thickness) + Vector2i.ONE * HudStone.BORDER * 2


func show_health(health: HudHealthBar) -> void:
	length = health.length()
	filled = health.red_end()
	lost_until = health.yellow_end()
	lost_opacity = health.yellow_opacity()


func _fit() -> void:
	pixel = HudScale.pixel(int(get_viewport().get_visible_rect().size.y))


func _repaint() -> void:
	if not is_node_ready() or look == null:
		return
	if length <= 0:
		_frame = null
		_resize()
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
	draw_texture_rect(_frame, Rect2(Vector2.ZERO, outer_size() * pixel), false)
	var parts: Dictionary[Texture2D, Rect2i] = drawn_parts()
	for texture: Texture2D in parts:
		_draw_part(texture, parts[texture], lost_opacity if texture == _lost else 1.0)


func drawn_parts() -> Dictionary[Texture2D, Rect2i]:
	return {_filling: filled_part(), _lost: lost_part()}


## Both parts are in HUD pixels, from the corner of the inside. Without a width there is nothing to see.
func filled_part() -> Rect2i:
	return _part(0, filled)


func lost_part() -> Rect2i:
	return _part(filled, lost_until)


## Where a part of the inside is within the node, in screen pixels.
func on_screen(part: Rect2i) -> Rect2i:
	return Rect2i((part.position + Vector2i.ONE * HudStone.BORDER) * pixel, part.size * pixel)


func _part(from: int, until: int) -> Rect2i:
	from = clampi(from, 0, length)
	return Rect2i(from, 0, maxi(0, clampi(until, 0, length) - from), thickness)


func _draw_part(texture: Texture2D, part: Rect2i, opacity: float) -> void:
	if part.has_area():
		draw_texture_rect_region(texture, on_screen(part), part, Color(1.0, 1.0, 1.0, opacity))

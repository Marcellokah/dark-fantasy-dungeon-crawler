class_name CarvedTitle
extends Control
## The game title as worn, carved stone. Every layer stays on whole screen pixels, so it is sharp.

const FONT: FontFile = preload("res://assets/fonts/jacquard12/Jacquard12-Regular.ttf")
## The font is only sharp at whole multiples of this size.
const GRID: int = 21

@export var text: String = "":
	set(value):
		text = value
		update_minimum_size()
		queue_redraw()
@export var face: Color = Color("b8b3a3")
@export var lit_edge: Color = Color("ece7d6")
@export var dark_edge: Color = Color("45443f")
@export var outline: Color = Color(0.02, 0.02, 0.03, 0.9)

var _unit: int = 1
var _stone: ShaderMaterial = ShaderMaterial.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stone.shader = preload("res://src/menu/carved_title.gdshader")
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = 12
	noise.frequency = 0.045
	_stone.set_shader_parameter(&"clouds", ImageTexture.create_from_image(noise.get_seamless_image(128, 128)))
	material = _stone


## Letters are twice as coarse as the menu text: one font pixel covers two units.
func fit(unit: int) -> void:
	_unit = unit
	_stone.set_shader_parameter(&"cell", 2.0 * unit)
	_stone.set_shader_parameter(&"origin", Vector2(0, _baseline()))
	update_minimum_size()
	queue_redraw()


func font_size() -> int:
	return GRID * 2 * _unit


func _get_minimum_size() -> Vector2:
	return FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size()).ceil()


func _draw() -> void:
	var at: Vector2 = Vector2(0, _baseline())
	var edge: Vector2 = Vector2.ONE * _unit
	draw_string_outline(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size(), 4 * _unit, outline)
	draw_string(FONT, at + edge, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size(), dark_edge)
	draw_string(FONT, at - edge, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size(), lit_edge)
	draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size(), face)


func _baseline() -> float:
	return roundf(FONT.get_ascent(font_size()))

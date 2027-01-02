class_name ZoneTour
extends Node3D
## Walk through every zone. Number keys jump to a zone, N goes to the next one.

const ZONES: Array[String] = [
	"overgrown_ruins", "sunken_canals", "hungry_kitchens", "gothic_crypt", "burnt_library",
	"frozen_prison", "bone_chapel", "blind_mine", "root_heart", "white_hall",
]

@export var walk_speed: float = 4.0
@export var run_speed: float = 7.5
@export var mouse_sensitivity: float = 0.0025

var _index: int = 0
var _hall: ZoneHall
var _body: CharacterBody3D = CharacterBody3D.new()
var _camera: Camera3D = Camera3D.new()
var _title: Label = Label.new()


func _ready() -> void:
	# Set here and not in the project, because the menu camera must not be smoothed.
	get_tree().physics_interpolation = true
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = capsule
	shape.position.y = 0.9
	_body.add_child(shape)
	_camera.position.y = 1.65
	_camera.fov = 70.0
	_body.add_child(_camera)
	add_child(_body)
	var layer: CanvasLayer = CanvasLayer.new()
	_title.add_theme_font_override(&"font", load("res://assets/fonts/jersey10/Jersey10-Regular.ttf") as Font)
	_title.add_theme_font_size_override(&"font_size", 30)
	_title.add_theme_color_override(&"font_color", Color("e8dcc0"))
	_title.add_theme_color_override(&"font_outline_color", Color("0c0a08"))
	_title.add_theme_constant_override(&"outline_size", 8)
	_title.position = Vector2(28, 20)
	layer.add_child(_title)
	add_child(layer)
	show_zone(0)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func show_zone(index: int) -> void:
	_index = wrapi(index, 0, ZONES.size())
	if _hall != null:
		_hall.free()
	_hall = (load("res://scenes/zones/%s.tscn" % ZONES[_index]) as PackedScene).instantiate()
	add_child(_hall)
	_body.position = Vector3(0, 0.05, 17)
	_body.velocity = Vector3.ZERO
	_body.reset_physics_interpolation()
	_body.rotation = Vector3.ZERO
	_camera.rotation = Vector3.ZERO
	_camera.make_current()
	_title.text = "%d. %s\nWASD séta · Shift futás · N következő · 1-9, 0 zóna · Esc egér" % [_index + 1, _hall.look.title]


func zone_title() -> String:
	return _hall.look.title


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion: Vector2 = (event as InputEventMouseMotion).relative * mouse_sensitivity
		_body.rotate_y(-motion.x)
		_camera.rotation.x = clampf(_camera.rotation.x - motion.y, -1.4, 1.4)
	elif event is InputEventMouseButton and event.is_pressed():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.is_pressed() and not event.is_echo():
		var key: Key = (event as InputEventKey).physical_keycode
		if key == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif key == KEY_N:
			show_zone(_index + 1)
		elif key >= KEY_0 and key <= KEY_9:
			show_zone(9 if key == KEY_0 else key - KEY_1)


func _physics_process(delta: float) -> void:
	var wish: Vector3 = Vector3(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), 0,
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	var speed: float = run_speed if Input.is_physical_key_pressed(KEY_SHIFT) else walk_speed
	var flat: Vector3 = _body.basis * wish.normalized() * speed
	_body.velocity = Vector3(flat.x, _body.velocity.y - 20.0 * delta, flat.z)
	_body.move_and_slide()

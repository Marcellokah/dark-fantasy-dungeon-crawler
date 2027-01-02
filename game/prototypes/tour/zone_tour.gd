class_name ZoneTour
extends Node3D
## Walk through every zone. The gate at the end of a hall leads to the next one, the last one back to the menu.

const ZONES: Array[String] = [
	"overgrown_ruins", "sunken_canals", "hungry_kitchens", "gothic_crypt", "burnt_library",
	"frozen_prison", "bone_chapel", "blind_mine", "root_heart", "black_sun",
]
## Working titles, still proposals.
const NAMES: Array[String] = [
	"Overgrown Ruins", "Sunken Canals", "Hungry Kitchens", "Gothic Crypt", "Burnt Library",
	"Frozen Prison", "Bone Chapel", "Blind Mine", "Root Heart", "Black Sun",
]
const MENU: String = "res://prototypes/tour/tour_menu.tscn"
const HINT: String = "WASD walk   Shift run   N next zone   1-9, 0 jump   Esc menu"

## The menu sets this before it opens the tour.
static var start_zone: int = 0

@export var walk_speed: float = 4.0
@export var run_speed: float = 7.5
@export var mouse_sensitivity: float = 0.0025
@export var fade_time: float = 0.45
@export var title_time: float = 3.0
@export var save_path: String = "user://prototype_save.json"

## Tests replace this, so they do not change the running scene.
var open_menu: Callable = _open_menu

var _index: int = 0
var _hall: ZoneHall
var _body: CharacterBody3D = CharacterBody3D.new()
var _camera: Camera3D = Camera3D.new()
var _title: Label = Label.new()
var _hint: Label = Label.new()
var _fade: ColorRect = ColorRect.new()
var _leaving: bool = false
var _title_tween: Tween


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
	_write(_title, "res://assets/fonts/jacquard12/Jacquard12-Regular.ttf", 96)
	_title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_title.offset_top = 90.0
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_write(_hint, "res://assets/fonts/jersey10/Jersey10-Regular.ttf", 20)
	_hint.text = HINT
	_hint.position = Vector2(24, 16)
	_hint.modulate.a = 0.6
	_fade.color = Color.BLACK
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for control: Control in [_title, _hint, _fade]:
		layer.add_child(control)
	add_child(layer)
	show_zone(start_zone)
	create_tween().tween_property(_fade, ^"color:a", 0.0, fade_time)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func show_zone(index: int) -> void:
	_index = wrapi(index, 0, ZONES.size())
	if _hall != null:
		_hall.free()
	_hall = (load(_scene_of(_index)) as PackedScene).instantiate()
	add_child(_hall)
	_body.position = Vector3(0, 0.05, 17)
	_body.velocity = Vector3.ZERO
	_body.reset_physics_interpolation()
	_body.rotation = Vector3.ZERO
	_camera.rotation = Vector3.ZERO
	_camera.make_current()
	var gate: ZoneGate = ZoneGate.new()
	_hall.add_child(gate)
	gate.build(_hall, _look_of(_index + 1) if _index + 1 < ZONES.size() else null)
	gate.entered.connect(_on_gate_entered)
	_show_title(NAMES[_index])
	# Continue in the menu returns to the zone reached last.
	if SaveGame.new(save_path).create(_scene_of(_index)) != OK:
		push_warning("The reached zone was not saved.")


static func zone_index(level: String) -> int:
	return ZONES.find(level.get_file().get_basename())


func _exit_tree() -> void:
	get_tree().physics_interpolation = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_gate_entered() -> void:
	if _leaving:
		return
	_leaving = true
	var tween: Tween = create_tween()
	tween.tween_property(_fade, ^"color:a", 1.0, fade_time)
	if _index + 1 == ZONES.size():
		tween.tween_callback(func() -> void: open_menu.call())
		return
	tween.tween_callback(func() -> void:
		show_zone(_index + 1)
		_leaving = false)
	tween.tween_property(_fade, ^"color:a", 0.0, fade_time)


func _open_menu() -> void:
	get_tree().change_scene_to_file(MENU)


func _scene_of(index: int) -> String:
	return "res://scenes/zones/%s.tscn" % ZONES[index]


func _look_of(index: int) -> ZoneLook:
	return load("res://assets/zones/%s.tres" % ZONES[index])


func _show_title(text: String) -> void:
	_title.text = text
	_title.modulate.a = 1.0
	if _title_tween != null:
		_title_tween.kill()
	_title_tween = create_tween()
	_title_tween.tween_interval(title_time)
	_title_tween.tween_property(_title, ^"modulate:a", 0.0, 1.0)


func _write(label: Label, font: String, size: int) -> void:
	label.add_theme_font_override(&"font", load(font) as Font)
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", Color("e8dcc0"))
	label.add_theme_color_override(&"font_outline_color", Color("0c0a08"))
	label.add_theme_constant_override(&"outline_size", 8)


func zone_title() -> String:
	return _hall.look.title


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion: Vector2 = (event as InputEventMouseMotion).relative * mouse_sensitivity
		_body.rotate_y(-motion.x)
		_camera.rotation.x = clampf(_camera.rotation.x - motion.y, -1.4, 1.4)
	elif event is InputEventMouseButton and event.is_pressed():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif not _leaving and event is InputEventKey and event.is_pressed() and not event.is_echo():
		var key: Key = (event as InputEventKey).physical_keycode
		if key == KEY_ESCAPE:
			open_menu.call()
		elif key == KEY_N:
			show_zone(_index + 1)
		elif key >= KEY_0 and key <= KEY_9:
			show_zone(9 if key == KEY_0 else key - KEY_1)


func _physics_process(delta: float) -> void:
	if _leaving:
		return
	var wish: Vector3 = Vector3(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), 0,
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	var speed: float = run_speed if Input.is_physical_key_pressed(KEY_SHIFT) else walk_speed
	var flat: Vector3 = _body.basis * wish.normalized() * speed
	_body.velocity = Vector3(flat.x, _body.velocity.y - 20.0 * delta, flat.z)
	_body.move_and_slide()

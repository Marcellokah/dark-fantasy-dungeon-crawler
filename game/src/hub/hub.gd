class_name Hub
extends Node3D
## The place between two runs. For now the paladin can only walk around in it.

@onready var hall: HubHall = $Hall
@onready var player: Player = $Paladin
@onready var camera: CombatCamera = $Camera


func _ready() -> void:
	player.global_transform = ($Hall/Spawn1 as Marker3D).global_transform
	player.use_camera(camera)
	# Screenshots and tests add the hub by hand and keep the mouse.
	if get_tree().current_scene == self:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _exit_tree() -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

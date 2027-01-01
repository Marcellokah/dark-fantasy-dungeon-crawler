extends Node3D
## Close view of the three characters, for judging the art style.


func _ready() -> void:
	add_child(CryptLevel.new())
	_place(-1.7, true, false, 1.0)
	_place(0.15, false, false, 1.0)
	_place(2.2, false, true, 1.5)
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.position = Vector3(-1.5, 2.6, 9.0)
	lamp.light_color = Color("ffd2a0")
	lamp.light_energy = 2.2
	lamp.omni_range = 9.0
	lamp.shadow_enabled = true
	add_child(lamp)
	var camera: Camera3D = Camera3D.new()
	camera.fov = 50.0
	camera.position = Vector3(0.2, 1.7, 11.2)
	add_child(camera)
	camera.look_at(Vector3(0.35, 1.5, 6.0))
	camera.make_current()


func _place(x: float, is_player: bool, bulky: bool, size: float) -> void:
	var rig: FighterRig = FighterRig.new()
	rig.position = Vector3(x, 0, 6.0)
	rig.rotation.y = PI - 0.35
	rig.scale = Vector3.ONE * size
	add_child(rig)
	rig.build(is_player, bulky)

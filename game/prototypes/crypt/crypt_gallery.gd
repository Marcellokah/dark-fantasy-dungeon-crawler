extends Node3D
## A fixed view of the hall without fighting, to compare surfaces and light.


func _ready() -> void:
	CryptStage.build(self)
	var rig: FighterRig = FighterRig.new()
	add_child(rig)
	rig.build(true, false)
	rig.position = Vector3(-1.9, 0, 9.4)
	rig.rotation.y = -0.9
	var camera: Camera3D = Camera3D.new()
	camera.fov = 68.0
	add_child(camera)
	camera.position = Vector3(1.6, 1.75, 13.6)
	camera.look_at(Vector3(-3.6, 1.9, 5.2))
	camera.make_current()

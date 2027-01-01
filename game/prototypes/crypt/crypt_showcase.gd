extends Node3D
## Stages one frozen moment of combat for QA screenshots.


func _ready() -> void:
	var crypt: Crypt = (load("res://prototypes/crypt/crypt.tscn") as PackedScene).instantiate()
	add_child(crypt)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	crypt.player.position = Vector3(0.6, 0.05, -9.6)
	crypt.player.look_toward(0.25)
	crypt.boss.position = Vector3(-0.4, 0.05, -12.6)
	crypt.boss.awake = true
	crypt.player.reset_physics_interpolation()
	crypt.boss.reset_physics_interpolation()
	crypt.player.lock_target = crypt.boss
	await get_tree().create_timer(0.35).timeout
	crypt.player.try_light()

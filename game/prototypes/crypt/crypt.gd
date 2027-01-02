class_name Crypt
extends Node3D
## Prototype scene: one hall, three skeletons, one boss. Everything is built in code.

const KEYS: Dictionary[StringName, Key] = {
	&"crypt_forward": KEY_W, &"crypt_back": KEY_S, &"crypt_left": KEY_A, &"crypt_right": KEY_D,
	&"crypt_sprint": KEY_SHIFT, &"crypt_roll": KEY_SPACE, &"crypt_lock": KEY_Q, &"crypt_drink": KEY_E,
	&"crypt_restart": KEY_R, &"crypt_next_look": KEY_T, &"crypt_release_mouse": KEY_ESCAPE, &"crypt_light": KEY_NONE, &"crypt_heavy": KEY_NONE,
	&"crypt_look_left": KEY_NONE, &"crypt_look_right": KEY_NONE, &"crypt_look_up": KEY_NONE, &"crypt_look_down": KEY_NONE,
}
const PAD_BUTTONS: Dictionary[StringName, JoyButton] = {
	&"crypt_roll": JOY_BUTTON_B, &"crypt_light": JOY_BUTTON_RIGHT_SHOULDER, &"crypt_heavy": JOY_BUTTON_Y,
	&"crypt_drink": JOY_BUTTON_X, &"crypt_lock": JOY_BUTTON_RIGHT_STICK, &"crypt_sprint": JOY_BUTTON_LEFT_SHOULDER, &"crypt_restart": JOY_BUTTON_START,
}
const PAD_AXES: Dictionary[StringName, Vector2i] = {
	&"crypt_left": Vector2i(JOY_AXIS_LEFT_X, -1), &"crypt_right": Vector2i(JOY_AXIS_LEFT_X, 1),
	&"crypt_forward": Vector2i(JOY_AXIS_LEFT_Y, -1), &"crypt_back": Vector2i(JOY_AXIS_LEFT_Y, 1),
	&"crypt_look_left": Vector2i(JOY_AXIS_RIGHT_X, -1), &"crypt_look_right": Vector2i(JOY_AXIS_RIGHT_X, 1),
	&"crypt_look_up": Vector2i(JOY_AXIS_RIGHT_Y, -1), &"crypt_look_down": Vector2i(JOY_AXIS_RIGHT_Y, 1),
}

var player: CryptPlayer = CryptPlayer.new()
var boss: CryptEnemy
var enemies: Array[CryptEnemy] = []
var finished: bool = false
var _hud: CryptHud = CryptHud.new()
var _audio: CryptAudio = CryptAudio.new()
var _freeze_until: int = 0
var _spark_process: ParticleProcessMaterial = ParticleProcessMaterial.new()
var _spark_mesh: BoxMesh = BoxMesh.new()


func _ready() -> void:
	# Set here and not in the project, because the menu camera must not be smoothed.
	get_tree().physics_interpolation = true
	_register_input()
	_prepare_sparks()
	CryptStage.build(self)
	add_child(_hud)
	add_child(_audio)
	player.position = Vector3(0, 0.05, 14.5)
	add_child(player)
	_connect_fighter(player)
	for at: Vector3 in [Vector3(-1.8, 0.05, 4.5), Vector3(2.0, 0.05, -1.0), Vector3(-2.2, 0.05, -3.5)]:
		_spawn(at, false)
	boss = _spawn(Vector3(0, 0.05, -14.0), true)
	player.rules.health_changed.connect(func(now: float, top: float) -> void: _hud.set_bar(&"health", now, top))
	player.rules.stamina_changed.connect(func(now: float, top: float) -> void: _hud.set_bar(&"stamina", now, top))
	boss.rules.health_changed.connect(func(now: float, top: float) -> void: _hud.set_bar(&"boss", now, top))
	player.flasks_changed.connect(_hud.set_flasks)
	player.rolled.connect(func() -> void: _audio.play(&"roll", -12.0))
	_hud.set_flasks(player.flasks)
	_hud.fade_hint()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(_delta: float) -> void:
	if _freeze_until > 0 and Time.get_ticks_msec() >= _freeze_until:
		_freeze_until = 0
		Engine.time_scale = 1.0
	_hud.show_boss(boss.awake and boss.state != CryptFighter.State.DEAD)
	_hud.mark_target(player.camera, player.lock_target if player.is_locked() else null)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"crypt_restart"):
		get_tree().reload_current_scene()
	elif event.is_action_pressed(&"crypt_next_look"):
		CryptLook.cycle()
		get_tree().reload_current_scene()
	elif event.is_action_pressed(&"crypt_release_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.is_pressed() and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _spawn(at: Vector3, is_boss: bool) -> CryptEnemy:
	var enemy: CryptEnemy = CryptEnemy.new()
	enemy.is_boss = is_boss
	enemy.target = player
	enemy.position = at
	enemy.rotation.y = PI
	add_child(enemy)
	_connect_fighter(enemy)
	enemies.append(enemy)
	return enemy


func _connect_fighter(fighter: CryptFighter) -> void:
	fighter.swung.connect(func(_move: AttackMove) -> void: _audio.play(&"swing", -12.0))
	fighter.hit_landed.connect(_on_hit_landed)
	fighter.died.connect(_on_died.bind(fighter))


func _on_hit_landed(target: CryptFighter, damage: float) -> void:
	var strong: bool = damage >= 40.0
	_audio.play(&"hurt" if target == player else &"hit", -4.0)
	player.shake(0.75 if strong or target == player else 0.4)
	Engine.time_scale = 0.05
	_freeze_until = Time.get_ticks_msec() + (110 if strong else 60)
	_sparks(target.global_position + Vector3.UP * 1.1)


func _on_died(fighter: CryptFighter) -> void:
	_audio.play(&"death", -5.0)
	if finished:
		return
	if fighter == player:
		finished = true
		_hud.announce("MEGHALTÁL", Color("9c1c1c"))
	elif fighter == boss:
		finished = true
		player.protected = true
		for enemy: CryptEnemy in enemies:
			enemy.target = null
		_hud.announce("AZ ŐR ELBUKOTT", Color("d9b45a"))


## Shared by all hits, so a hit never has to compile a shader.
func _prepare_sparks() -> void:
	_spark_process.direction = Vector3.UP
	_spark_process.spread = 75.0
	_spark_process.initial_velocity_min = 2.0
	_spark_process.initial_velocity_max = 5.5
	_spark_process.gravity = Vector3(0, -12, 0)
	_spark_mesh.size = Vector3.ONE * 0.035
	var glow: StandardMaterial3D = StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(4.0, 1.7, 0.6)
	_spark_mesh.material = glow


func _sparks(at: Vector3) -> void:
	var particles: GPUParticles3D = GPUParticles3D.new()
	particles.amount = 20
	particles.lifetime = 0.5
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.process_material = _spark_process
	particles.draw_pass_1 = _spark_mesh
	particles.finished.connect(particles.queue_free)
	add_child(particles)
	particles.global_position = at


func _register_input() -> void:
	for action: StringName in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.2)
		if KEYS[action] != KEY_NONE:
			var key: InputEventKey = InputEventKey.new()
			key.physical_keycode = KEYS[action]
			InputMap.action_add_event(action, key)
		if PAD_BUTTONS.has(action):
			var button: InputEventJoypadButton = InputEventJoypadButton.new()
			button.button_index = PAD_BUTTONS[action]
			InputMap.action_add_event(action, button)
		if PAD_AXES.has(action):
			var axis: InputEventJoypadMotion = InputEventJoypadMotion.new()
			axis.axis = PAD_AXES[action].x as JoyAxis
			axis.axis_value = PAD_AXES[action].y
			InputMap.action_add_event(action, axis)
		if action in [&"crypt_light", &"crypt_heavy"]:
			var mouse: InputEventMouseButton = InputEventMouseButton.new()
			mouse.button_index = MOUSE_BUTTON_LEFT if action == &"crypt_light" else MOUSE_BUTTON_RIGHT
			InputMap.action_add_event(action, mouse)

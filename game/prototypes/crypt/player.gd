class_name CryptPlayer
extends CryptFighter
## Third-person souls-like controls: free camera, lock-on, roll, light and heavy attack, flask.

signal flasks_changed(left: int)
signal rolled

const WALK_SPEED: float = 4.2
const SPRINT_SPEED: float = 6.4
const SPRINT_COST: float = 14.0
const ROLL_TIME: float = 0.6
const ROLL_SPEED: float = 7.2
const ROLL_COST: float = 24.0
const ROLL_SAFE_FROM: float = 0.05
const ROLL_SAFE_UNTIL: float = 0.4
const DRINK_TIME: float = 1.1
const DRINK_HEAL: float = 45.0
const BUFFER_TIME: float = 0.35
const LOCK_RANGE: float = 14.0

var flasks: int = 3
var lock_target: CryptFighter
var camera: Camera3D
var _camera_yaw: float = 0.0
var _camera_pitch: float = -0.22
var _camera_focus: Node3D = Node3D.new()
var _arm: SpringArm3D = SpringArm3D.new()
var _roll_direction: Vector3 = Vector3.FORWARD
var _combo: int = 0
var _healed: bool = false
var _winded: bool = false
var _buffered: Callable
var _buffer_left: float = 0.0
var _trauma: float = 0.0
var _shake_clock: float = 0.0
var _light: Array[AttackMove] = [
	AttackMove.new(AttackMove.Style.SLASH_RIGHT, Vector3(0.2, 0.14, 0.24), 22.0, 17.0, 2.1, 130.0, 3.5),
	AttackMove.new(AttackMove.Style.SLASH_LEFT, Vector3(0.18, 0.14, 0.28), 24.0, 17.0, 2.1, 130.0, 3.5),
]
var _heavy: AttackMove = AttackMove.new(AttackMove.Style.OVERHEAD, Vector3(0.48, 0.14, 0.42), 48.0, 34.0, 2.4, 70.0, 5.0)


func _ready() -> void:
	setup(&"player", 100.0, 100.0)
	_camera_focus.top_level = true
	# The camera moves every rendered frame, so the engine must not interpolate it again.
	_camera_focus.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_camera_focus)
	_arm.spring_length = 3.9
	_arm.collision_mask = 1
	_arm.margin = 0.25
	_arm.shape = SphereShape3D.new()
	(_arm.shape as SphereShape3D).radius = 0.2
	_camera_focus.add_child(_arm)
	camera = Camera3D.new()
	camera.fov = 62.0
	_arm.add_child(camera)
	camera.make_current()
	_camera_focus.global_position = global_position + Vector3.UP * 1.5


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion: Vector2 = (event as InputEventMouseMotion).screen_relative
		_turn_camera(-motion * 0.0028)
	elif event is InputEventMouseButton and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return # This click only captures the mouse.
	elif event.is_action_pressed(&"crypt_light"):
		request(try_light)
	elif event.is_action_pressed(&"crypt_heavy"):
		request(try_heavy)
	elif event.is_action_pressed(&"crypt_roll"):
		request(try_roll)
	elif event.is_action_pressed(&"crypt_drink"):
		request(try_drink)
	elif event.is_action_pressed(&"crypt_lock"):
		toggle_lock()


func _physics_process(delta: float) -> void:
	rules.tick(delta)
	_buffer_left = maxf(_buffer_left - delta, 0.0)
	if _buffer_left > 0.0 and _buffered.call():
		_buffer_left = 0.0
	if state == State.ATTACK and state_time < move.windup and is_locked():
		face(lock_target.global_position - global_position, delta * 12.0)
	if not process_shared_states(delta):
		match state:
			State.ROLL:
				_process_roll(delta)
			State.DRINK:
				_process_drink(delta)
			_:
				_process_free(delta)
	apply_motion(delta)


func _process(delta: float) -> void:
	_turn_camera(-Input.get_vector(&"crypt_look_left", &"crypt_look_right", &"crypt_look_up", &"crypt_look_down") * delta * 2.8)
	if lock_target != null and not is_locked():
		lock_target = null
	if is_locked():
		var to_target: Vector3 = lock_target.global_position - global_position
		_camera_yaw = lerp_angle(_camera_yaw, atan2(-to_target.x, -to_target.z), 1.0 - exp(-7.0 * delta))
		_camera_pitch = lerpf(_camera_pitch, -0.24, 1.0 - exp(-4.0 * delta))
	_camera_focus.global_position = _camera_focus.global_position.lerp(get_global_transform_interpolated().origin + Vector3.UP * 1.5, 1.0 - exp(-12.0 * delta))
	_camera_focus.rotation = Vector3(_camera_pitch, _camera_yaw, 0)
	_trauma = maxf(_trauma - delta * 1.8, 0.0)
	_shake_clock += delta
	var shake: float = _trauma * _trauma
	camera.h_offset = sin(_shake_clock * 51.0) * 0.12 * shake
	camera.v_offset = sin(_shake_clock * 67.0) * 0.1 * shake


## Runs the action now, or shortly after the current one ends.
func request(action: Callable) -> void:
	if not action.call():
		_buffered = action
		_buffer_left = BUFFER_TIME


func try_light() -> bool:
	# A press near the end of a light attack chains into the next one.
	if state == State.ATTACK and move in _light:
		if state_time <= move.windup + move.active + 0.05 or rules.stamina <= 0.0:
			return false
		change_state(State.FREE)
		_combo = (_combo + 1) % _light.size()
	elif state == State.FREE:
		_combo = 0
	else:
		return false
	return start_attack(_light[_combo])


func try_heavy() -> bool:
	return start_attack(_heavy)


func try_roll() -> bool:
	if state != State.FREE or not rules.spend_stamina(ROLL_COST):
		return false
	var wanted: Vector3 = _wanted_direction()
	_roll_direction = wanted.normalized() if wanted.length() > 0.1 else forward()
	change_state(State.ROLL)
	rolled.emit()
	return true


func try_drink() -> bool:
	if state != State.FREE or flasks <= 0:
		return false
	flasks -= 1
	_healed = false
	flasks_changed.emit(flasks)
	change_state(State.DRINK)
	return true


func is_invulnerable() -> bool:
	return super() or (state == State.ROLL and state_time >= ROLL_SAFE_FROM and state_time <= ROLL_SAFE_UNTIL)


func is_locked() -> bool:
	return is_instance_valid(lock_target) and lock_target.state != State.DEAD and global_position.distance_to(lock_target.global_position) < LOCK_RANGE * 1.3


func toggle_lock() -> void:
	if is_locked():
		lock_target = null
		return
	lock_target = null
	var best: float = LOCK_RANGE
	for node: Node in get_tree().get_nodes_in_group(&"fighters"):
		var other: CryptFighter = node as CryptFighter
		if other == null or other.team == team or other.state == State.DEAD:
			continue
		var distance: float = global_position.distance_to(other.global_position)
		if distance < best:
			best = distance
			lock_target = other


func shake(amount: float) -> void:
	_trauma = minf(_trauma + amount, 1.0)


func look_toward(yaw: float) -> void:
	_camera_yaw = yaw
	rotation.y = yaw


func _process_free(delta: float) -> void:
	var direction: Vector3 = _wanted_direction()
	var wants_sprint: bool = Input.is_action_pressed(&"crypt_sprint")
	if not wants_sprint:
		_winded = false
	var sprinting: bool = wants_sprint and not _winded and direction.length() > 0.1
	if sprinting:
		rules.spend_stamina(SPRINT_COST * delta)
		# Out of breath: sprint again only after letting go of the key.
		_winded = rules.stamina <= 0.0
	var target: Vector3 = direction * (SPRINT_SPEED if sprinting else WALK_SPEED)
	var blend: float = 1.0 - exp(-11.0 * delta)
	velocity.x = lerpf(velocity.x, target.x, blend)
	velocity.z = lerpf(velocity.z, target.z, blend)
	if is_locked() and not sprinting:
		face(lock_target.global_position - global_position, delta * 12.0)
	else:
		face(direction, delta * 12.0)
	rig.animate_move(delta, Vector2(velocity.x, velocity.z).length(), global_transform.basis.inverse() * direction)


func _process_roll(delta: float) -> void:
	var progress: float = clampf(state_time / ROLL_TIME, 0.0, 1.0)
	var speed: float = ROLL_SPEED * (1.0 - 0.65 * progress * progress)
	velocity.x = _roll_direction.x * speed
	velocity.z = _roll_direction.z * speed
	face(_roll_direction, delta * 25.0)
	rig.animate_roll(delta, progress)
	if state_time >= ROLL_TIME:
		change_state(State.FREE)


func _process_drink(delta: float) -> void:
	slow_down(delta, 8.0)
	rig.animate_drink(delta)
	if not _healed and state_time >= DRINK_TIME * 0.6:
		_healed = true
		rules.heal(DRINK_HEAL)
	if state_time >= DRINK_TIME:
		change_state(State.FREE)


func _wanted_direction() -> Vector3:
	var input: Vector2 = Input.get_vector(&"crypt_left", &"crypt_right", &"crypt_forward", &"crypt_back")
	return Basis(Vector3.UP, _camera_yaw) * Vector3(input.x, 0, input.y)


func _turn_camera(amount: Vector2) -> void:
	_camera_yaw = wrapf(_camera_yaw + amount.x, -PI, PI)
	_camera_pitch = clampf(_camera_pitch + amount.y, -1.1, 0.5)

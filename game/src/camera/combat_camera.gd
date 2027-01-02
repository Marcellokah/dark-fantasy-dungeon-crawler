class_name CombatCamera
extends Camera3D
## Follows the player from behind, stays in front of walls, and can lock on to an enemy.
## Whoever adds it sets the player and the enemies, and captures the mouse.

## The new target, or null.
signal lock_changed(target: Node3D)

## Walls this close to the margin count as touched, because the physics queries
## do not agree on walls exactly at the margin.
const TOUCH_TOLERANCE: float = 0.01

@export var lock_rules: LockRules = LockRules.new()
## Walls and floors. Characters must not be on these layers.
@export_flags_3d_physics var wall_mask: int = 1

@export_group("Distance")
@export_range(0.5, 20.0, 0.1, "suffix:m") var distance: float = 4.0
## The point above the player's feet that the camera turns around.
@export_range(0.0, 5.0, 0.05, "suffix:m") var pivot_height: float = 1.6
## Keeps this much space to walls.
@export_range(0.05, 1.0, 0.05, "suffix:m") var wall_margin: float = 0.25
## Used instead where there is no room for that, as with the player's back to a wall.
## Any smaller and the corners of the near plane would reach into the wall.
@export_range(0.08, 1.0, 0.01, "suffix:m") var tight_wall_margin: float = 0.1
## Goes back this fast once a wall is out of the way. Comes closer at once.
@export_range(0.1, 50.0, 0.1, "suffix:m/s") var return_speed: float = 6.0
## Pushed closer than this, the player's model would fill the picture, so it is hidden.
@export_range(0.0, 5.0, 0.05, "suffix:m") var hide_distance: float = 1.0
## Has to be this much further away to show the model again, so it does not flicker.
@export_range(0.0, 1.0, 0.05, "suffix:m") var show_margin: float = 0.2
## Higher values follow the player more tightly.
@export_range(1.0, 60.0, 0.5) var follow_speed: float = 15.0

@export_group("Looking around")
## Degrees per pixel of mouse movement.
@export_range(0.01, 1.0, 0.01) var mouse_speed: float = 0.12
@export_range(10.0, 720.0, 5.0, "suffix:°/s") var stick_speed: float = 200.0
## Negative angles look down.
@export_range(-89.0, 0.0, 1.0, "suffix:°") var lowest_pitch: float = -60.0
@export_range(0.0, 89.0, 1.0, "suffix:°") var highest_pitch: float = 35.0

@export_group("Lock")
@export_range(-60.0, 0.0, 1.0, "suffix:°") var lock_pitch: float = -18.0
## Looks past the player from the side, otherwise the player would hide a close enemy.
@export_range(-45.0, 45.0, 1.0, "suffix:°") var lock_side_angle: float = 20.0
## Higher values turn to the enemy faster.
@export_range(1.0, 60.0, 0.5) var lock_turn_speed: float = 10.0
## The height on both characters between which walls are looked for.
@export_range(0.0, 5.0, 0.05, "suffix:m") var sight_height: float = 1.2

var player: Node3D = null
## Optional. Hidden while the camera is too close to it.
var player_model: Node3D = null
## The living enemies. Removing one also ends the lock on it.
var enemies: Array[Node3D] = []
## Off while a menu is open.
var input_enabled: bool = true
## Where the camera looks, in degrees. Zero yaw looks along -Z.
var yaw: float = 0.0
var pitch: float = -12.0

var _lock: LockOn
var _target: Node3D = null
var _pivot: Vector3 = Vector3.ZERO
var _length: float = 0.0
var _wall_shape: SphereShape3D = SphereShape3D.new()


func _ready() -> void:
	top_level = true
	# Moves every frame, so it must not be interpolated itself. With physics interpolation
	# turned on for the scene tree it follows the interpolated position of the player.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# After the player has moved.
	process_priority = 10
	process_physics_priority = 10
	_lock = LockOn.new(lock_rules)


## Call this after placing the player, otherwise the camera glides there.
func snap_behind(to_follow: Node3D) -> void:
	player = to_follow
	yaw = rad_to_deg(player.global_rotation.y)
	_pivot = _wanted_pivot()
	_length = distance
	update_view(0.0)


## The enemy the camera is locked on to, or null.
func locked_target() -> Node3D:
	return _target if _lock.active and is_instance_valid(_target) else null


## Locks on to the closest enemy in sight, or lets go.
func toggle_lock() -> void:
	if _lock.active:
		release_lock()
		return
	if not is_instance_valid(player):
		return
	var closest: Node3D = null
	for index: int in enemies.size():
		if not is_instance_valid(enemies[index]):
			continue
		var enemy: Node3D = enemies[index]
		if not _lock.can_start(_distance_to(enemy), _sees(enemy)):
			continue
		if closest == null or _distance_to(enemy) < _distance_to(closest):
			closest = enemy
	if closest != null:
		_target = closest
		_lock.start()
		lock_changed.emit(closest)


func release_lock() -> void:
	if not _lock.active:
		return
	_lock.stop()
	_target = null
	lock_changed.emit(null)


## Turns the camera by this many degrees. Without effect while locked on.
func look(turn: Vector2) -> void:
	if _lock.active:
		return
	yaw = wrapf(yaw - turn.x, -180.0, 180.0)
	pitch = clampf(pitch - turn.y, lowest_pitch, highest_pitch)


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		look(motion.screen_relative * mouse_speed)
	elif event.is_action_pressed(&"lock_on"):
		toggle_lock()


func _physics_process(delta: float) -> void:
	update_lock(delta)


func _process(delta: float) -> void:
	if input_enabled:
		look(Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down") * stick_speed * delta)
	update_view(delta)


## Lets go of the enemy when it is dead, too far away or hidden for too long.
func update_lock(delta: float) -> void:
	if not _lock.active:
		return
	if not is_instance_valid(player) or not is_instance_valid(_target) or not enemies.has(_target):
		release_lock()
		return
	_lock.advance(delta, _distance_to(_target), _sees(_target))
	if not _lock.active:
		_target = null
		lock_changed.emit(null)


func update_view(delta: float) -> void:
	if not is_instance_valid(player):
		return
	if locked_target() != null:
		_turn_to_target(delta)
	var head: Vector3 = _wanted_pivot()
	_pivot = _pivot.lerp(head, _share(follow_speed, delta))
	# Lagging behind must not take the pivot through the corner of a wall.
	_pivot = head + (_pivot - head) * _free_share(head, _pivot)
	var view: Basis = Basis.from_euler(Vector3(deg_to_rad(pitch), deg_to_rad(yaw), 0.0))
	var free: float = distance * _free_share(_pivot, _pivot + view.z * distance)
	_length = minf(free, _length + return_speed * delta)
	global_transform = Transform3D(view, _pivot + view.z * _length)
	if is_instance_valid(player_model):
		player_model.visible = _length >= hide_distance + (0.0 if player_model.visible else show_margin)


func _turn_to_target(delta: float) -> void:
	var offset: Vector3 = _position_of(_target) - _position_of(player)
	var share: float = _share(lock_turn_speed, delta)
	pitch = lerpf(pitch, lock_pitch, share)
	if Vector2(offset.x, offset.z).length() > 0.05:
		var wanted: float = atan2(-offset.x, -offset.z) + deg_to_rad(lock_side_angle)
		yaw = wrapf(rad_to_deg(lerp_angle(deg_to_rad(yaw), wanted, share)), -180.0, 180.0)


## The share of the rest that is covered in this time, the same at any frame rate.
static func _share(speed: float, delta: float) -> float:
	return 1.0 - exp(-speed * delta)


func _wanted_pivot() -> Vector3:
	return _position_of(player) + Vector3.UP * pivot_height


func _position_of(node: Node3D) -> Vector3:
	return node.get_global_transform_interpolated().origin


func _distance_to(enemy: Node3D) -> float:
	return player.global_position.distance_to(enemy.global_position)


func _sees(enemy: Node3D) -> bool:
	var up: Vector3 = Vector3.UP * sight_height
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			player.global_position + up, enemy.global_position + up, wall_mask)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## How much of this way is free of walls, from 0 to 1.
func _free_share(from: Vector3, to: Vector3) -> float:
	if from.is_equal_approx(to):
		return 1.0
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = _wall_shape
	query.transform = Transform3D(Basis.IDENTITY, from)
	query.collision_mask = wall_mask
	for margin: float in [wall_margin, tight_wall_margin]:
		_wall_shape.radius = margin + TOUCH_TOLERANCE
		query.motion = Vector3.ZERO
		# cast_motion ignores walls that the shape touches at the start, and would go through them.
		if space.intersect_shape(query, 1).is_empty():
			_wall_shape.radius = margin
			query.motion = to - from
			return space.cast_motion(query)[0]
	return 0.0

class_name CryptFighter
extends CharacterBody3D
## Shared combat body of the player and the enemies.

signal hit_landed(target: CryptFighter, damage: float)
signal swung(move: AttackMove)
signal died

enum State { FREE, ATTACK, ROLL, DRINK, STAGGER, DEAD }

const GRAVITY: float = 20.0

var rules: CombatRules
var rig: FighterRig = FighterRig.new()
var state: State = State.FREE
var state_time: float = 0.0
var move: AttackMove
var team: StringName
var body_radius: float = 0.35
var stagger_time: float = 0.45
## Hits weaker than this do not interrupt the fighter.
var poise: float = 0.0
var protected: bool = false
var _already_hit: Array[CryptFighter] = []
var _swing_announced: bool = false


func setup(fighter_team: StringName, health: float, stamina: float, bulky: bool = false) -> void:
	team = fighter_team
	rules = CombatRules.new(health, stamina)
	rules.depleted.connect(_on_depleted)
	collision_layer = 2
	collision_mask = 1 | 2
	var shape: CapsuleShape3D = CapsuleShape3D.new()
	shape.radius = body_radius
	shape.height = 1.8
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.9
	add_child(collider)
	add_child(rig)
	rig.build(team == &"player", bulky)
	add_to_group(&"fighters")


func start_attack(new_move: AttackMove) -> bool:
	if state != State.FREE or not rules.spend_stamina(new_move.stamina_cost):
		return false
	move = new_move
	_already_hit.clear()
	_swing_announced = false
	change_state(State.ATTACK)
	return true


func change_state(new_state: State) -> void:
	if state == State.DEAD:
		return
	state = new_state
	state_time = 0.0


func is_invulnerable() -> bool:
	return protected or state == State.DEAD


## Returns false when the hit was avoided.
func take_hit(amount: float, from: Vector3) -> bool:
	if is_invulnerable():
		return false
	rules.damage(amount)
	rig.flash()
	if rules.is_alive() and amount > poise:
		change_state(State.STAGGER)
		var away: Vector3 = global_position - from
		away.y = 0.0
		velocity = away.normalized() * 3.5
	return true


func face(direction: Vector3, weight: float) -> void:
	direction.y = 0.0
	if direction.length_squared() > 0.0001:
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), clampf(weight, 0.0, 1.0))


func forward() -> Vector3:
	return -global_transform.basis.z


## Attack, stagger and death behave the same for everyone. Returns true if it handled the frame.
func process_shared_states(delta: float) -> bool:
	state_time += delta
	match state:
		State.ATTACK:
			var active: bool = move.is_active(state_time)
			slow_down(delta, 14.0)
			if active:
				if not _swing_announced:
					_swing_announced = true
					velocity = forward() * move.lunge
					swung.emit(move)
				_strike()
			rig.animate_attack(delta, move, state_time)
			if state == State.ATTACK and state_time >= move.duration():
				change_state(State.FREE)
			return true
		State.STAGGER:
			slow_down(delta, 9.0)
			rig.animate_stagger(delta)
			if state_time >= stagger_time:
				change_state(State.FREE)
			return true
		State.DEAD:
			slow_down(delta, 9.0)
			rig.animate_death(delta, state_time)
			return true
	return false


func apply_motion(delta: float) -> void:
	velocity.y = -0.5 if is_on_floor() else velocity.y - GRAVITY * delta
	move_and_slide()


func slow_down(delta: float, rate: float) -> void:
	var keep: float = exp(-rate * delta)
	velocity.x *= keep
	velocity.z *= keep


func _strike() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"fighters"):
		var other: CryptFighter = node as CryptFighter
		if other == null or other.team == team or other in _already_hit:
			continue
		if not CombatRules.in_arc(global_transform, other.global_position, move.reach + other.body_radius, move.arc):
			continue
		if _is_wall_between(other):
			continue
		_already_hit.append(other)
		if other.take_hit(move.damage, global_position):
			hit_landed.emit(other, move.damage)


func _is_wall_between(other: CryptFighter) -> bool:
	var chest: Vector3 = Vector3.UP * 1.1
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(global_position + chest, other.global_position + chest, 1)
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _on_depleted() -> void:
	change_state(State.DEAD)
	collision_layer = 0
	collision_mask = 1
	died.emit()

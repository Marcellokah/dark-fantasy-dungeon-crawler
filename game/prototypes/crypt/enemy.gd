class_name CryptEnemy
extends CryptFighter
## Waits, hunts, winds up visibly, strikes, then backs off for a moment.

const AGGRO_RANGE: float = 8.5

var is_boss: bool = false
var target: CryptFighter
var awake: bool = false
var _cooldown: float = 0.0
var _speed: float = 2.3
var _strafe: float = 1.0
var _attacks: Array[AttackMove] = []
var _next: int = 0


func _ready() -> void:
	if is_boss:
		body_radius = 0.42
		setup(&"undead", 320.0, 100.0, true)
		rig.scale = Vector3.ONE * 1.5
		poise = 30.0
		_speed = 2.7
		_attacks = [
			AttackMove.new(AttackMove.Style.SLASH_RIGHT, Vector3(0.7, 0.18, 0.55), 28.0, 1.0, 3.0, 140.0, 5.0),
			AttackMove.new(AttackMove.Style.SLASH_LEFT, Vector3(0.45, 0.18, 0.7), 28.0, 1.0, 3.0, 140.0, 5.0),
			AttackMove.new(AttackMove.Style.OVERHEAD, Vector3(1.05, 0.16, 0.95), 46.0, 1.0, 3.4, 60.0, 8.0),
		]
	else:
		setup(&"undead", 60.0, 100.0)
		stagger_time = 0.55
		_attacks = [
			AttackMove.new(AttackMove.Style.OVERHEAD, Vector3(0.65, 0.14, 0.6), 20.0, 1.0, 2.0, 70.0, 3.5),
			AttackMove.new(AttackMove.Style.SLASH_RIGHT, Vector3(0.55, 0.14, 0.6), 16.0, 1.0, 2.0, 120.0, 3.0),
		]


func _physics_process(delta: float) -> void:
	rules.tick(delta)
	_cooldown = maxf(_cooldown - delta, 0.0)
	var to_target: Vector3 = Vector3.ZERO
	if is_instance_valid(target) and target.state != State.DEAD:
		to_target = target.global_position - global_position
		to_target.y = 0.0
		if to_target.length() < AGGRO_RANGE or rules.health < rules.max_health:
			awake = true
	else:
		awake = false
	# Tracks the target early in the windup only, so a late roll gets behind it.
	if state == State.ATTACK and state_time < move.windup * 0.7:
		face(to_target, delta * 5.0)
	if not process_shared_states(delta):
		_process_hunt(delta, to_target)
	apply_motion(delta)


func _process_hunt(delta: float, to_target: Vector3) -> void:
	var wanted: Vector3 = Vector3.ZERO
	if awake:
		var distance: float = to_target.length()
		var direction: Vector3 = to_target.normalized()
		var side: Vector3 = direction.cross(Vector3.UP) * _strafe
		face(to_target, delta * 6.0)
		if _cooldown > 0.0 and distance < 4.0:
			wanted = (side - direction * 0.35) * _speed * 0.5
		elif distance > _attacks[_next].reach * 0.95:
			wanted = direction * _speed
		elif start_attack(_attacks[_next]):
			_next = (_next + 1) % _attacks.size()
			_strafe = -_strafe
			_cooldown = move.duration() + (0.5 if is_boss else 1.1)
	var blend: float = 1.0 - exp(-8.0 * delta)
	velocity.x = lerpf(velocity.x, wanted.x, blend)
	velocity.z = lerpf(velocity.z, wanted.z, blend)
	if state == State.FREE:
		rig.animate_move(delta, Vector2(velocity.x, velocity.z).length(), global_transform.basis.inverse() * wanted.normalized())

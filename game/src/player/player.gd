class_name Player
extends CharacterBody3D
## The paladin in the world: reads the controls, moves the body, and exchanges hits with the enemies.
## The rules themselves are in PlayerMotion, PlayerAttacks and Defender.

signal died

const GRAVITY_SETTING: String = "physics/3d/default_gravity"

@export var moves: WeaponMoves
@export var roll: CombatAction
@export var parry: CombatAction
@export var combat_rules: CombatRules = CombatRules.new()
@export var movement_rules: MovementRules = MovementRules.new()

## Only for a player without a run, see use_stats().
@export_group("Base values")
@export_range(1.0, 10000.0) var max_health: float = 120.0
@export_range(1.0, 10000.0) var max_stamina: float = 100.0
## Per second.
@export_range(0.0, 10000.0) var stamina_regen: float = 40.0
@export_range(0.0, 10000.0) var defence: float = 0.0

## Turn off while a menu is open. A running action still goes on to its end.
var input_enabled: bool = true:
	set(enabled):
		input_enabled = enabled
		if not enabled and runner != null:
			runner.forget_request()
var sheet: StatSheet
var health: Health
var stamina: Stamina
var runner: ActionRunner
var defender: Defender
var attacks: PlayerAttacks
var motion: PlayerMotion

var _camera: CombatCamera = null
var _opponents: Dictionary[Node3D, EnemyBrain] = {}
var _dead: bool = false

@onready var model: PaladinModel = $Model


func _ready() -> void:
	# After the enemies, before the camera. So all hits of a step are settled at its end.
	process_physics_priority = 5
	if sheet == null:
		sheet = StatSheet.new({
			StatModifier.Stat.MAX_HEALTH: max_health, StatModifier.Stat.MAX_STAMINA: max_stamina,
			StatModifier.Stat.STAMINA_REGEN: stamina_regen, StatModifier.Stat.DEFENCE: defence,
			StatModifier.Stat.DAMAGE: StatSheet.UNSCALED, StatModifier.Stat.SKILL_POWER: StatSheet.UNSCALED,
		})
		health = Health.new(sheet)
	stamina = Stamina.new(sheet, combat_rules)
	runner = ActionRunner.new(stamina, combat_rules)
	defender = Defender.new(health, stamina, runner)
	attacks = PlayerAttacks.new(moves, defender, runner, sheet)
	motion = PlayerMotion.new(movement_rules, defender, stamina, runner)
	health.changed.connect(_on_health_changed)
	model.show_player(self)


## Plays with the values and the health of a run, which last from scene to scene. The stamina starts full.
## Call it before the player enters the scene.
func use_stats(run_sheet: StatSheet, run_health: Health) -> void:
	assert(not is_node_ready(), "The player already has its own values.")
	sheet = run_sheet
	health = run_health


## Moving and lock-on follow this camera. Call it after placing the player.
func use_camera(camera: CombatCamera) -> void:
	_camera = camera
	camera.player_model = model
	camera.snap_behind(self)


## The player can fight this enemy until it leaves the scene or is removed.
func add_opponent(node: Node3D, brain: EnemyBrain) -> void:
	_opponents[node] = brain
	node.tree_exiting.connect(func() -> void: remove_opponent(node), CONNECT_ONE_SHOT)


func remove_opponent(node: Node3D) -> void:
	_opponents.erase(node)


func is_dead() -> bool:
	return _dead


func _physics_process(delta: float) -> void:
	# The rotation of the node is the truth, so the player can be placed like any other node.
	defender.facing = flat(-global_basis.z).normalized()
	_find_targets()
	_read_input()
	var way: Vector3 = motion.advance(delta)
	global_rotation.y = atan2(-defender.facing.x, -defender.facing.z)
	velocity = Vector3(way.x / delta, velocity.y, way.z / delta)
	if not is_on_floor():
		velocity.y -= float(ProjectSettings.get_setting(GRAVITY_SETTING)) * delta
	move_and_slide()
	_find_targets()
	attacks.settle()


func _find_targets() -> void:
	attacks.targets.clear()
	motion.obstacles.clear()
	for node: Node3D in _opponents:
		var offset: Vector3 = node.global_position - global_position
		attacks.targets[_opponents[node]] = offset
		if not _opponents[node].is_dead():
			motion.obstacles.append(offset)
	var locked: Node3D = _camera.locked_target() if is_instance_valid(_camera) else null
	# The dead do not turn.
	motion.target = flat(locked.global_position - global_position) if locked != null and not _dead else Vector3.ZERO


func _read_input() -> void:
	var active: bool = input_enabled and not _dead
	stamina.shield_held = active and Input.is_action_pressed(&"block")
	# Also while a menu is open, otherwise closing it would look like a new press. Without a wish there is no sprint.
	stamina.sprint_held = Input.is_action_pressed(&"sprint")
	motion.wish = _wished_direction() if active else Vector3.ZERO
	if not active:
		return
	# Not from events: a trigger sends a new one for every small movement.
	if Input.is_action_just_pressed(&"attack_light"):
		attacks.light()
	if Input.is_action_just_pressed(&"attack_heavy"):
		attacks.heavy()
	if Input.is_action_just_pressed(&"parry"):
		runner.request(parry)
	if Input.is_action_just_pressed(&"roll"):
		runner.request(roll)


## Forward is where the camera looks, or towards the enemy while locked on.
func _wished_direction() -> Vector3:
	var input: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	var yaw: float = 0.0
	if not motion.target.is_zero_approx():
		yaw = atan2(-motion.target.x, -motion.target.z)
	elif is_instance_valid(_camera):
		yaw = deg_to_rad(_camera.yaw)
	return Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, yaw)


func _on_health_changed() -> void:
	if not _dead and health.current <= 0:
		_dead = true
		died.emit()


## The direction without its height.
static func flat(direction: Vector3) -> Vector3:
	return Vector3(direction.x, 0.0, direction.z)

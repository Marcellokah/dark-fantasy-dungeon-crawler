class_name Enemy
extends CharacterBody3D
## An enemy in the world: moves and turns as its brain decides. Its strikes are settled by the player.

signal died

const GRAVITY_SETTING: String = "physics/3d/default_gravity"
## The number of the layer "characters" in the project settings.
const CHARACTERS_LAYER: int = 2

@export var rules: EnemyRules

## Set before entering the tree for a repeatable fight.
var random: RandomNumberGenerator = RandomNumberGenerator.new()
var brain: EnemyBrain

var _player: Player = null
var _dead: bool = false

@onready var model: SkeletonModel = $Model


func _ready() -> void:
	brain = EnemyBrain.new(rules, random)
	brain.health.changed.connect(_on_health_changed)
	model.show_enemy(self)


## From now on the two can hurt each other.
func fight(player: Player) -> void:
	_player = player
	player.add_opponent(self, brain)


func is_dead() -> bool:
	return _dead


func _physics_process(delta: float) -> void:
	# The rotation of the node is the truth, so it can be placed like any other node.
	brain.facing = Player.flat(-global_basis.z).normalized()
	var way: Vector3 = Vector3.ZERO
	if _has_reason_to_act():
		brain.advance(delta, _player.global_position - global_position)
		global_rotation.y = atan2(-brain.facing.x, -brain.facing.z)
		way = brain.velocity
	else:
		brain.velocity = Vector3.ZERO
	velocity = Vector3(way.x, velocity.y, way.z)
	if not is_on_floor():
		velocity.y -= float(ProjectSettings.get_setting(GRAVITY_SETTING)) * delta
	move_and_slide()


## With a dead player it only ends what it has begun.
func _has_reason_to_act() -> bool:
	if not is_instance_valid(_player):
		return false
	return not _player.is_dead() or brain.runner.is_busy() or brain.runner.is_staggered()


func _on_health_changed() -> void:
	if not _dead and brain.is_dead():
		_dead = true
		# Nobody stumbles over the remains, and nobody pushes them: they only rest on the floor.
		collision_layer = 0
		set_collision_mask_value(CHARACTERS_LAYER, false)
		died.emit()

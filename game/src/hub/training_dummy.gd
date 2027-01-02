class_name TrainingDummy
extends EnemyBrain
## An enemy that never acts and never dies: its health comes back. Since it is an EnemyBrain, the
## attacks of the player, the lock of the camera and the HUD treat it like any other enemy.
## Nothing may be paid for it. At the end of its health, health.changed reports 0 and then the full health.

var _dummy_rules: DummyRules
var _since_hit: float = INF


func _init(rules: DummyRules = DummyRules.new()) -> void:
	_dummy_rules = rules
	var enemy_rules: EnemyRules = EnemyRules.new()
	enemy_rules.max_health = rules.max_health
	super(enemy_rules)


## It never looks for the player. Only a hit makes it a fight, for a moment.
func has_noticed() -> bool:
	return _since_hit < _dummy_rules.fight_time


## Only the time of the refill passes, also during the short freeze of a hit.
func advance(delta: float, _to_player: Vector3) -> void:
	_since_hit += delta
	if health.current < health.maximum() and _since_hit >= _dummy_rules.refill_time - TIME_SLACK:
		health.refill()


## Returns the health lost, even if it is already back.
func receive(damage: float) -> int:
	_since_hit = 0.0
	var lost: int = health.hit(damage)
	if health.current <= 0:
		health.refill()
	return lost

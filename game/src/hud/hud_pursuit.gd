class_name HudPursuit
extends RefCounted
## Whether any living enemy is after the player: it has noticed the player, and has not gone back to its
## place since. An EnemyBrain never forgets the player by itself, so going back has to be told.

var _enemies: Array[EnemyBrain] = []
## Those that went back to their places.
var _returned: Array[EnemyBrain] = []


## The enemies of the room the player is in.
func set_enemies(enemies: Array[EnemyBrain]) -> void:
	_enemies = enemies.duplicate()
	_returned.clear()


func add(enemy: EnemyBrain) -> void:
	_enemies.append(enemy)


func remove(enemy: EnemyBrain) -> void:
	_enemies.erase(enemy)
	_returned.erase(enemy)


## Call it on RoomFight.enemies_returned.
func enemies_returned() -> void:
	_returned = _enemies.duplicate()


## Call it when the player comes back into the room: who has noticed the player is a pursuer again.
func room_entered() -> void:
	_returned.clear()


func is_chased() -> bool:
	# Whoever has forgotten the player can notice them anew.
	_returned = _returned.filter(func(enemy: EnemyBrain) -> bool: return enemy.has_noticed())
	return _enemies.any(func(enemy: EnemyBrain) -> bool:
		return enemy.has_noticed() and not enemy.is_dead() and enemy not in _returned)

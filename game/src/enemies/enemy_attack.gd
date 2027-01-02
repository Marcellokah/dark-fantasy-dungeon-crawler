class_name EnemyAttack
extends Resource
## One attack an enemy can choose. It consists of one or more strikes that follow each other.

@export var id: StringName = &""
## The chance compared to the other attacks of the enemy.
@export_range(0.0, 100.0) var weight: float = 1.0
@export var strikes: Array[CombatAction] = []

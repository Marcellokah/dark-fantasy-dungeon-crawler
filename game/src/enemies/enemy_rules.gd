class_name EnemyRules
extends Resource
## The tunable numbers of one kind of enemy.

@export_range(1, 10000) var max_health: int = 80
@export_range(0.0, 20.0, 0.1, "suffix:m/s") var speed: float = 2.5
## Notices the player from this close, or when hit.
@export_range(0.0, 100.0, 0.1, "suffix:m") var notice_range: float = 12.0
@export_range(0.0, 20.0, 0.1, "suffix:m") var attack_range: float = 2.2

@export_group("Turning")
## While approaching and waiting, per second.
@export_range(0.0, 1080.0, 1.0, "suffix:°") var turn_speed: float = 180.0
## During the windup of a strike, per second. Once the blade moves, there is no turning.
@export_range(0.0, 1080.0, 1.0, "suffix:°") var windup_turn_speed: float = 120.0
## Walks only when looking this close to the player's direction, otherwise turns on the spot.
@export_range(0.0, 180.0, 1.0, "suffix:°") var walk_angle: float = 60.0

@export_group("Attacks")
@export var attacks: Array[EnemyAttack] = []
@export_range(1, 10) var max_repeats: int = 2
@export_range(0.0, 10.0, 0.1, "suffix:s") var min_wait: float = 0.6
@export_range(0.0, 10.0, 0.1, "suffix:s") var max_wait: float = 1.4

@export_group("Stagger")
## This much damage within the window interrupts the enemy.
@export_range(0.0, 10000.0) var poise: float = 40.0
@export_range(0.0, 20.0, 0.1, "suffix:s") var poise_window: float = 3.0
@export_range(0.0, 10.0, 0.1, "suffix:s") var poise_stagger: float = 0.8
## After that stagger, damage does not count towards the next one for this long.
@export_range(0.0, 20.0, 0.1, "suffix:s") var poise_immunity: float = 3.0
## After its strike was parried.
@export_range(0.0, 10.0, 0.1, "suffix:s") var defenceless_time: float = 2.0

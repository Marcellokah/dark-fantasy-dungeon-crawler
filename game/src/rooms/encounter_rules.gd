class_name EncounterRules
extends Resource
## The tunable numbers of how many and how strong enemies a room gets.

@export_group("Points per area")
## The first fight of the area.
@export var opening: PackedInt32Array = [3, 5, 8]
@export var middle: PackedInt32Array = [4, 7, 10]
## The fight right before a rest.
@export var peak: PackedInt32Array = [5, 9, 13]
@export var hard_middle: PackedInt32Array = [6, 11, 15]
@export var hard_peak: PackedInt32Array = [8, 13, 18]
## Shared by the enemies beside the elite.
@export var beside_elite: PackedInt32Array = [3, 5, 8]
## The most expensive kind an area may have.
@export var max_kind_points: PackedInt32Array = [2, 3, 3]

@export_group("Enemies")
## Smallest and largest number in a normal room.
@export var count_alone: Vector2i = Vector2i(3, 6)
@export var count_together: Vector2i = Vector2i(4, 8)
@export_range(0, 10) var beside_elite_alone: int = 3
@export_range(0, 10) var beside_elite_together: int = 4
@export_range(1, 10) var max_group_size: int = 3
## The elite counts as one. More groups do not fit into every floor plan with enough space between them.
@export_range(1, 10) var max_groups: int = 3

@export_group("Two players")
## Rounded up.
@export_range(1.0, 5.0, 0.05) var points_together: float = 1.5
@export_range(1, 100) var max_points_together: int = 24

@export_group("Rewards")
## Experience and embers of a whole normal room, each.
@export_range(0, 1000) var normal_room_reward: int = 50
## Of the enemies beside the elite, each.
@export_range(0, 1000) var beside_elite_reward: int = 30
## Of the elite itself, each.
@export_range(0, 1000) var elite_reward: int = 50

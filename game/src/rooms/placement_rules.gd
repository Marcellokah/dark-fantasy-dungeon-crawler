class_name PlacementRules
extends Resource
## The tunable numbers of where things stand in a room. All lengths are in metres.

@export_group("Enemies")
## Free space around the middle of each group, for rolling and for the camera.
@export_range(1, 10) var clear_radius: int = 4
## No enemy stands closer to the entrance.
@export_range(0.0, 40.0, 0.5) var safe_distance: float = 14.0
## Enemies of two groups are this far apart, or there is a wall between them.
@export_range(0.0, 40.0, 0.5) var group_distance: float = 10.0
## How far the members of a pair and of a trio stand from the middle of their group.
@export_range(0.0, 3.0, 0.1) var pair_spread: float = 1.0
@export_range(0.0, 3.0, 0.1) var trio_spread: float = 1.2

@export_group("Objects")
@export var landmark_size: Vector2i = Vector2i(2, 2)
## The landmark is at least this far from the entrance, and can be seen from there.
@export_range(0.0, 40.0, 0.5) var landmark_distance: float = 8.0
@export_range(0, 10) var max_cover: int = 3
## Plants grow in this many places. How many of them are used depends on the reward.
@export_range(1, 20) var plant_spots: int = 6
@export_range(0.0, 20.0, 0.5) var plant_distance: float = 3.0

@export_group("Attempts")
## How often the groups are placed again in the same floor plan.
@export_range(1, 100) var placements: int = 3
## How many floor plans are tried before the simple room is used.
@export_range(1, 100) var layouts: int = 20

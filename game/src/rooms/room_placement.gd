class_name RoomPlacement
extends RefCounted
## Where things stand in a room, in metres on its floor plan.

## One list of positions for each group of the encounter, in the same order.
var groups: Array[PackedVector2Array] = []
## The middle of each group, with free space around it.
var centers: PackedVector2Array = []
## Only used in elite rooms. The elite is the last of the centers.
var has_elite: bool = false
## Cells where plants can grow, along the walls.
var plants: Array[Vector2i] = []
## The cell where the item appears after the fight.
var item: Vector2i


func elite() -> Vector2:
	return centers[centers.size() - 1]

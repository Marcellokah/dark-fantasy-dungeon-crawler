class_name LayoutRules
extends Resource
## The tunable numbers of the floor plans. All lengths are in cells of one metre.

@export_group("Choice")
@export var first_area: Array[RoomLayout.Shape] = []
@export var second_area: Array[RoomLayout.Shape] = []
@export var third_area: Array[RoomLayout.Shape] = []
@export_range(1, 5) var max_per_area: int = 2

@export_group("Limits")
## Width and length every room has to keep.
@export var smallest_room: Vector2i = Vector2i(14, 24)
@export var largest_room: Vector2i = Vector2i(28, 40)
@export_range(1, 10) var passage: int = 4

@export_group("Sizes")
## Smallest and largest size of each shape, in the order of RoomLayout.Shape.
@export var smallest: Array[Vector2i] = []
@export var largest: Array[Vector2i] = []
## Width of the two halves of the corner room, and of the arms of the cross.
@export var corner_width: Vector2i = Vector2i(12, 14)
@export var arm_width: Vector2i = Vector2i(10, 12)
## Width of the gaps in the broken wall.
@export var gap_width: Vector2i = Vector2i(4, 6)
## Distance from one row of pillars to the next.
@export_range(4, 20) var pillar_step: int = 12
@export var pillar_size: Vector2i = Vector2i(2, 2)
## How thick the broken wall is, and how far from the middle of the room it can stand.
@export_range(1, 4) var broken_wall_depth: int = 2
@export_range(0, 6) var broken_wall_shift: int = 2
## Height of the gallery and depth of the pit, in levels of half a metre.
@export_range(2, 10) var gallery_height: int = 4
## How deep the platform at the far end of the gallery is, in metres.
@export_range(4, 15) var gallery_platform: int = 10
@export_range(1, 10) var pit_depth: int = 4


func shapes(area: int) -> Array[RoomLayout.Shape]:
	return [first_area, second_area, third_area][area]

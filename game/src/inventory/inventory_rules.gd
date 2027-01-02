class_name InventoryRules
extends Resource
## The tunable numbers of the backpack and the worn equipment.

## Columns and rows of the grid.
@export var grid_size: Vector2i = Vector2i(10, 4)
## How many runes the weapon holds.
@export_range(0, 6) var rune_slots: int = 3

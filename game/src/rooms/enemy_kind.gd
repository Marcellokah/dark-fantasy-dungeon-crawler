class_name EnemyKind
extends Resource
## One kind of enemy, as the room generator sees it.

@export var id: StringName = &""
## The price of one: 1 is simple, 2 is stronger, 3 is dangerous.
@export_range(1, 3) var points: int = 1

class_name LockRules
extends Resource
## When the camera may lock on to an enemy, and when it lets go.

@export_range(0.0, 100.0, 0.5, "suffix:m") var start_range: float = 15.0
## Lets go beyond this.
@export_range(0.0, 100.0, 0.5, "suffix:m") var end_range: float = 20.0
## Lets go when a wall hides the enemy for longer than this.
@export_range(0.0, 10.0, 0.1, "suffix:s") var hidden_time: float = 1.0

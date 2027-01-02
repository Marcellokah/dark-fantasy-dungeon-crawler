class_name FightRules
extends Resource
## The tunable numbers of how a fight in a room goes.

## The way on opens and the item appears this long after the last enemy died.
@export_range(0.0, 1.0, 0.05, "suffix:s") var open_delay: float = 0.5
## After nobody was in the room for this long, the living enemies go back to their places and heal.
@export_range(0.0, 60.0, 0.5, "suffix:s") var return_delay: float = 5.0

@export_group("Ambush")
## At most this share of the enemies hides.
@export_range(0.0, 1.0, 0.05) var hidden_share: float = 0.5
## The fallen rise when this share of the other enemies is dead.
@export_range(0.0, 1.0, 0.05) var rise_share: float = 0.5
## After an ambush starts, no strike lands for this long.
@export_range(0.0, 10.0, 0.1, "suffix:s") var warning_time: float = 1.5
@export var signs: Vector2i = Vector2i(2, 3)

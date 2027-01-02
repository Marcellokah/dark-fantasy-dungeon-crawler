class_name RevivalRules
extends Resource
## The tunable numbers of going down and being revived by the other player.

## A player on the ground dies after this long without help.
@export_range(0.0, 120.0, 0.5, "suffix:s") var down_time: float = 30.0
## The helper must hold the button this long without a break.
@export_range(0.0, 30.0, 0.1, "suffix:s") var revive_time: float = 3.0
## The largest distance between the two players.
@export_range(0.0, 10.0, 0.1, "suffix:m") var reach: float = 2.0
## Every revival takes this share of the maximum health until the next rest room.
@export_range(0.0, 1.0, 0.01) var health_penalty: float = 0.2
## All revivals together never take more than this.
@export_range(0.0, 1.0, 0.01) var max_health_penalty: float = 0.6
## The revived player stands up with this share of the lowered maximum.
@export_range(0.0, 1.0, 0.01) var revived_health: float = 0.4

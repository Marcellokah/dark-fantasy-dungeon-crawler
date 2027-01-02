class_name CombatRules
extends Resource
## The tunable numbers shared by all actions.

## A button pressed this long before the next action could start is remembered.
@export_range(0.0, 1.0, 0.01, "suffix:s") var buffer_time: float = 0.2
## Stamina starts to refill this long after an action, a sprint or a blocked hit.
@export_range(0.0, 5.0, 0.01, "suffix:s") var refill_delay: float = 0.6
## The refill speed with a raised shield, compared to the normal one.
@export_range(0.0, 1.0) var shield_refill_share: float = 0.5
## Stamina per second.
@export_range(0.0, 100.0) var sprint_cost: float = 12.0

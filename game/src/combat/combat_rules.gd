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
## The shield and the parry cover this much to the left and to the right.
@export_range(0.0, 180.0, 1.0, "suffix:°") var front_angle: float = 60.0
@export_range(0.0, 5.0, 0.01, "suffix:s") var guard_break_stagger: float = 1.0
@export_range(0.0, 5.0, 0.01, "suffix:s") var hurt_stagger: float = 0.4
## No further damage for this long after the stagger.
@export_range(0.0, 5.0, 0.01, "suffix:s") var hurt_protection: float = 0.3

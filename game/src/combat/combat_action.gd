class_name CombatAction
extends Resource
## The timing and cost of one action: an attack, a roll or a parry. Used by players and enemies.
## Every action has a windup, an active part and a recovery. For a roll the active part is the time
## without damage, for a parry it is the time in which it parries.

## What the active part does against strikes.
enum Guard { NONE, EVADE, PARRY }

@export var id: StringName = &""
@export_range(0.0, 5.0, 0.01, "suffix:s") var windup: float = 0.0
@export_range(0.0, 5.0, 0.01, "suffix:s") var active: float = 0.0
@export_range(0.0, 5.0, 0.01, "suffix:s") var recovery: float = 0.0
## Actions that cost nothing also start at zero stamina.
@export_range(0.0, 100.0) var stamina_cost: float = 0.0
## The share of the recovery after which a cancelling action may take over. 1.0 means never early.
@export_range(0.0, 1.0) var cancel_share: float = 1.0
## Whether this action may take over during the recovery of another one.
@export var cancels_recovery: bool = false
@export var guard: Guard = Guard.NONE
## Whether the guard works from the first moment to the last, not only in the active part.
@export var guards_throughout: bool = false

@export_group("Movement")
## A strike steps this far forward during its windup, a roll covers it from start to end.
@export_range(0.0, 20.0, 0.1, "suffix:m") var travel: float = 0.0
## Moves in the direction of the input instead of stepping forward. This makes it a roll.
@export var travels_throughout: bool = false

@export_group("Strike")
## Zero means that it is not a strike.
@export_range(0.0, 10000.0) var damage: float = 0.0
## Between the centres of the two characters.
@export_range(0.0, 20.0, 0.1, "suffix:m") var reach: float = 0.0
## The whole angle, half of it on each side.
@export_range(0.0, 360.0, 1.0, "suffix:°") var arc: float = 0.0


func duration() -> float:
	return windup + active + recovery


## The moment from which the given action may follow this one.
func opens_at(next: CombatAction) -> float:
	return windup + active + recovery * (cancel_share if next.cancels_recovery else 1.0)

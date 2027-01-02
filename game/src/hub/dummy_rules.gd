class_name DummyRules
extends Resource
## The tunable numbers of the training dummy.

## As much as the Skeleton Swordsman has.
@export_range(1, 10000) var max_health: int = 80
## Full again this long after the last hit.
@export_range(0.0, 60.0, 0.1, "suffix:s") var refill_time: float = 3.0
## A hit counts as a fight for this long, just enough for the HUD to see it. Its own calm time comes after.
@export_range(0.0, 10.0, 0.01, "suffix:s") var fight_time: float = 0.1

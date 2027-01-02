class_name StatRules
extends Resource
## The tunable numbers behind stats and damage.

## The defence that halves incoming damage.
@export_range(1.0, 1000.0) var half_damage_defence: float = 100.0
## Cooldowns never get shorter than this, however many bonuses are worn. 0.4 means -40%.
@export_range(0.0, 1.0) var max_cooldown_reduction: float = 0.4


## Health lost to a hit, rounded once at the end. Never negative, so a hit cannot heal.
func damage_after_defence(raw: float, defence: float) -> int:
	return maxi(0, roundi(raw * half_damage_defence / (half_damage_defence + maxf(0.0, defence))))

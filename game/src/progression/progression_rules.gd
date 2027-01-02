class_name ProgressionRules
extends Resource
## The tunable numbers of levels and skill points.

@export_group("Levels")
@export_range(1, 100) var max_level: int = 20
## The XP from level 1 to level 2. Each later level costs level_cost_step more than the one before.
@export_range(1, 10000) var first_level_cost: int = 200
@export_range(0, 1000) var level_cost_step: int = 50
## Extra health per level, as a share of the base health. 0.005 means +0.5%.
@export_range(0.0, 0.1, 0.001) var health_per_level: float = 0.005
@export_range(0, 10) var points_per_level: int = 1

@export_group("Skills")
## Skill points per skill, in unlocking order. The first skill is always known, so its price is unused.
@export var skill_costs: Array[int] = [0, 2, 3, 4]
## Skill points for the other variant of each skill.
@export var variant_costs: Array[int] = [2, 2, 3, 3]


## The XP needed to get from this level to the next one.
func level_cost(level: int) -> int:
	return first_level_cost + level_cost_step * (level - 1)


## The XP a new character needs to reach this level.
func xp_for_level(level: int) -> int:
	var total: int = 0
	for earlier: int in range(1, level):
		total += level_cost(earlier)
	return total

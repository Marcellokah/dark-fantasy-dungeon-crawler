class_name SpecialRules
extends Resource
## The tunable numbers of ambushes, event doors and hidden niches.

## How often an area has an ambush. It never has more than one.
@export_range(0.0, 1.0, 0.01) var ambush_chance: float = 0.6
## How often a normal room hides a niche. An area never has more than one.
@export_range(0.0, 1.0, 0.01) var niche_chance: float = 0.2
@export_range(0, 1000) var niche_embers: int = 15
## The events a run can have, each once at most. At least one per area.
## The Dying Wanderer joins them when its story is written.
@export var events: Array[StringName] = []

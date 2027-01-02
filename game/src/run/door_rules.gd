class_name DoorRules
extends Resource
## The tunable numbers of what the doors offer.

## How often a door leads to armor. The rest lead to a rune.
@export_range(0.0, 1.0, 0.01) var armor_share: float = 0.7
## How often an area has two hard doors instead of one, if its order has room for two.
@export_range(0.0, 1.0, 0.01) var two_hard_share: float = 0.5
## The plants a door can show, all equally likely. Bloodmoss is not among them: doors never reveal it.
@export var plants: Array[StringName] = []

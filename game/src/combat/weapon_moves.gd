class_name WeaponMoves
extends Resource
## The attacks of one weapon.

## The light attacks in the order of the combo.
@export var lights: Array[CombatAction] = []
@export var heavy: CombatAction
@export var riposte: CombatAction
## The combo goes on if the next light attack starts this soon after the last one ended.
@export_range(0.0, 5.0, 0.01, "suffix:s") var combo_window: float = 0.3

@export_group("Riposte")
@export_range(0.0, 20.0, 0.1, "suffix:m") var riposte_range: float = 2.5
## The enemy may be this much to the left or to the right.
@export_range(0.0, 180.0, 1.0, "suffix:°") var riposte_angle: float = 60.0

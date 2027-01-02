class_name MovementRules
extends Resource
## The tunable numbers of walking, turning and stepping. Distances of actions are in CombatAction.

@export_range(0.0, 20.0, 0.1, "suffix:m/s") var run_speed: float = 4.5
@export_range(0.0, 20.0, 0.1, "suffix:m/s") var sprint_speed: float = 6.5
@export_range(0.0, 20.0, 0.1, "suffix:m/s") var block_speed: float = 2.0
## Per second, while no action runs.
@export_range(0.0, 3600.0, 1.0, "suffix:°") var turn_speed: float = 720.0
## Per second, during the windup of an attack or a parry. Afterwards there is no turning.
@export_range(0.0, 3600.0, 1.0, "suffix:°") var windup_turn_speed: float = 360.0
## The step of an attack stops this far from an enemy, between the two centres.
@export_range(0.0, 10.0, 0.1, "suffix:m") var step_stop_distance: float = 1.0

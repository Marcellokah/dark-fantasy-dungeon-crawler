class_name HubTiming
extends Resource
## The tunable times of arriving in the hub and of riding the chain lift.

## The hero starts up at the campfire and stands up.
@export_range(0.0, 20.0, 0.1, "suffix:s") var awakening_time: float = 2.0
## Walking in through the gate after the awakening.
@export_range(0.0, 20.0, 0.1, "suffix:s") var entrance_time: float = 2.0
## Walking in through the gate after the camera flight of the main menu.
@export_range(0.0, 20.0, 0.1, "suffix:s") var menu_entrance_time: float = 1.5
## Turning black after a skip and at the bottom of the lift.
@export_range(0.0, 5.0, 0.1, "suffix:s") var fade_time: float = 0.5
## The ride down. It takes longer when the level is not loaded yet.
@export_range(0.0, 60.0, 0.1, "suffix:s") var descent_time: float = 5.0
## The longest way back up after a failed load. A short descent returns as quickly as it went down.
@export_range(0.0, 20.0, 0.1, "suffix:s") var return_time: float = 2.0

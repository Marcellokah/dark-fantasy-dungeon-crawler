class_name TourMenu
extends MainMenu
## The main menu, leading into the walk through the zones instead of the empty first level.

const TOUR: String = "res://prototypes/tour/zone_tour.tscn"


func _init() -> void:
	open_level = _open_zone


## The save holds the scene of a zone, and the tour starts there.
func _open_zone(level: String) -> bool:
	var index: int = ZoneTour.zone_index(level)
	if index < 0:
		return false
	ZoneTour.start_zone = index
	return get_tree().change_scene_to_file(TOUR) == OK

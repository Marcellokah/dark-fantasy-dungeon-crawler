class_name HubPlaces
extends RefCounted
## Finds the place of the Hub that the button belongs to. Needs no scene.

## Rounding must not decide at exactly the limit.
const SLACK: float = 0.001

var places: Array[HubPlace] = []

var _rules: PlaceRules


func _init(rules: PlaceRules = PlaceRules.new()) -> void:
	_rules = rules


## The closest place within reach, or null. The own place of the hero the player controls is left out,
## because there is nothing to do there. Others can still be offered without being ready, see notice().
func usable_from(position: Vector3, own_hero: CharacterData = null) -> HubPlace:
	var closest: HubPlace = null
	var closest_distance: float = _rules.reach + SLACK
	for place: HubPlace in places:
		if own_hero != null and place.hero == own_hero:
			continue
		var offset: Vector3 = place.position - position
		var distance: float = Vector2(offset.x, offset.z).length()
		if distance < closest_distance:
			closest = place
			closest_distance = distance
	return closest

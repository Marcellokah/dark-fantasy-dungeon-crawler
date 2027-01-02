class_name RunRules
extends Resource
## What a run is made of: the possible room orders of an area, and the zones of each depth.

enum Room { NORMAL, ELITE, REST, BOSS }

## One area per depth: upper, middle, lower.
const AREAS: int = 3

const _ROOM_OF: Dictionary[String, Room] = {
	"N": Room.NORMAL,
	"E": Room.ELITE,
	"R": Room.REST,
	"B": Room.BOSS,
}

## One letter per room. N: normal, E: elite, R: rest, B: boss. Each order is equally likely.
@export var area_orders: PackedStringArray = []

@export_group("Zones")
## File names in res://assets/zones/. Each depth needs at least two.
@export var upper_zones: Array[StringName] = []
@export var middle_zones: Array[StringName] = []
@export var lower_zones: Array[StringName] = []


func zones(area: int) -> Array[StringName]:
	return [upper_zones, middle_zones, lower_zones][area]


func rooms(order: int) -> Array[Room]:
	var result: Array[Room] = []
	for letter: String in area_orders[order]:
		result.append(_ROOM_OF[letter])
	return result

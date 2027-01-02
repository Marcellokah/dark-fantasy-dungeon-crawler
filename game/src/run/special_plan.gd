class_name SpecialPlan
extends RefCounted
## Decides where the ambush, the event door and the hidden niche of each area are.
## Areas and rooms count from 0, as in RunPlan.

enum Ambush { NONE, CLOSING_DOOR, RISING_DEAD }

## Stands for "no such room in this area".
const NOWHERE: int = -1

var _rules: SpecialRules
var _run: RunPlan
var _doors: DoorPlan


func _init(rules: SpecialRules, run: RunPlan, doors: DoorPlan) -> void:
	_rules = rules
	_run = run
	_doors = doors


## The kind of ambush in this room. Both doors before it lead into the same one.
func ambush(area: int, room: int) -> Ambush:
	if room == NOWHERE or room != ambush_room(area):
		return Ambush.NONE
	var random: RandomNumberGenerator = _run.area_random(area, &"ambush_kind")
	return Ambush.CLOSING_DOOR if random.randf() < _rules.closing_door_share else Ambush.RISING_DEAD


## A normal room, but not the first of the area and not one with a hard door. Can be NOWHERE.
## Seldom right after the elite, so that players cannot learn where it is.
func ambush_room(area: int) -> int:
	var random: RandomNumberGenerator = _run.area_random(area, &"ambush")
	if random.randf() >= _rules.ambush_chance:
		return NOWHERE
	var hard: Array[int] = _doors.hard_rooms(area)
	var rooms: Array[RunRules.Room] = _run.rooms(area)
	var possible: Array[int] = _normal_rooms(area).filter(
		func(room: int) -> bool: return room > 0 and room not in hard)
	var surprising: Array[int] = possible.filter(
		func(room: int) -> bool: return rooms[room - 1] != RunRules.Room.ELITE)
	var any: bool = surprising.is_empty() or random.randf() < _rules.after_elite_share
	return _pick(possible if any else surprising, random)


## The event door opens after the fight in this room. Another fight always follows,
## so that a curse matters.
func event_room(area: int) -> int:
	var rooms: Array[RunRules.Room] = _run.rooms(area)
	var possible: Array[int] = _normal_rooms(area).filter(func(room: int) -> bool:
		return room > 0 and rooms[room + 1] in [RunRules.Room.NORMAL, RunRules.Room.ELITE])
	return _pick(possible, _run.area_random(area, &"event_room"))


## What is behind the event door of this area.
func event(area: int) -> StringName:
	var left: Array[StringName] = _rules.events.duplicate()
	var random: RandomNumberGenerator = _run.area_random(0, &"events")
	for earlier: int in area:
		left.remove_at(random.randi_range(0, left.size() - 1))
	return left[random.randi_range(0, left.size() - 1)]


## The normal room with a hidden niche. Can be NOWHERE.
func niche_room(area: int) -> int:
	var random: RandomNumberGenerator = _run.area_random(area, &"niche")
	return _pick(_normal_rooms(area).filter(
		func(_room: int) -> bool: return random.randf() < _rules.niche_chance), random)


func _normal_rooms(area: int) -> Array[int]:
	var rooms: Array[RunRules.Room] = _run.rooms(area)
	var normal: Array[int] = []
	for room: int in rooms.size():
		if rooms[room] == RunRules.Room.NORMAL:
			normal.append(room)
	return normal


func _pick(rooms: Array[int], random: RandomNumberGenerator) -> int:
	return NOWHERE if rooms.is_empty() else rooms[random.randi_range(0, rooms.size() - 1)]

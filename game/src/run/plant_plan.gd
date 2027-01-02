class_name PlantPlan
extends RefCounted
## Decides which plants grow in the rooms of a run. Areas, rooms and doors count from 0, as in RunPlan.

var _rules: RewardRules
var _brewing: BrewingRules
var _door_rules: DoorRules
var _run: RunPlan
var _doors: DoorPlan


func _init(rules: RewardRules, brewing: BrewingRules, door_rules: DoorRules, run: RunPlan, doors: DoorPlan) -> void:
	_rules = rules
	_brewing = brewing
	_door_rules = door_rules
	_run = run
	_doors = doors


## Everything that grows in the room behind this door, for all players together. Empty where nobody fights.
func plants(area: int, room: int, door: int, players: int) -> Array[Plant]:
	var kinds: Array[StringName] = []
	match _run.rooms(area)[room]:
		RunRules.Room.NORMAL:
			for i: int in _rules.normal_plants:
				kinds.append(_doors.offers(area, room)[door].plant)
		RunRules.Room.ELITE:
			var random: RandomNumberGenerator = _run.room_random(area, room, door, &"elite_plants")
			for i: int in _rules.elite_plants:
				kinds.append(_door_rules.plants[random.randi_range(0, _door_rules.plants.size() - 1)])
	if room in healing_rooms(area):
		kinds.append(_rules.healing_plant)
	var result: Array[Plant] = []
	for kind: StringName in kinds:
		for player: int in players:
			result.append(_brewing.plant(kind))
	return result


## The rooms of an area with a healing plant. It depends on the room and not on the door,
## so a wrong choice cannot lose it.
func healing_rooms(area: int) -> Array[int]:
	var random: RandomNumberGenerator = _run.area_random(area, &"healing_rooms")
	var rooms: Array[RunRules.Room] = _run.rooms(area)
	var left: Array[int] = []
	for room: int in rooms.size():
		if rooms[room] in [RunRules.Room.NORMAL, RunRules.Room.ELITE]:
			left.append(room)
	var chosen: Array[int] = []
	for i: int in mini(_rules.healing_rooms, left.size()):
		chosen.append(left.pop_at(random.randi_range(0, left.size() - 1)))
	return chosen

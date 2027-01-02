class_name DoorPlan
extends RefCounted
## Decides which doors open before each room of a run, and what they offer.
## Areas, rooms and doors count from 0, as in RunPlan.

var _rules: DoorRules
var _run: RunPlan


func _init(rules: DoorRules, run: RunPlan) -> void:
	_rules = rules
	_run = run


## The doors that lead to this room: two before a normal or an elite room, one before the others.
## The first room of an area has one, because the start of the run or the zone door leads there.
## elites: the elite enemies of the zone. With a single one there is nothing to choose.
func offers(area: int, room: int, elites: Array[StringName] = []) -> Array[DoorOffer]:
	match _run.rooms(area)[room]:
		RunRules.Room.NORMAL:
			return _normal_offers(area, room)
		RunRules.Room.ELITE:
			return _elite_offers(area, room, elites)
		var other:
			return [DoorOffer.new(other)]


## The rooms of an area where one of the two doors is hard.
func hard_rooms(area: int) -> Array[int]:
	var singles: Array[Array] = []
	var pairs: Array[Array] = []
	var possible: Array[int] = _possible_hard_rooms(_run.rooms(area))
	for first: int in possible:
		singles.append([first])
		for second: int in possible:
			# Neighbours have no rest between them.
			if second > first + 1:
				pairs.append([first, second])
	var random: RandomNumberGenerator = _run.area_random(area, &"hard_rooms")
	var two: bool = random.randf() < _rules.two_hard_share and not pairs.is_empty()
	var sets: Array[Array] = pairs if two else singles
	var chosen: Array[int] = []
	chosen.assign(sets[random.randi_range(0, sets.size() - 1)])
	return chosen


## Normal rooms with a choice that do not come right after the elite.
func _possible_hard_rooms(rooms: Array[RunRules.Room]) -> Array[int]:
	var possible: Array[int] = []
	for room: int in range(1, rooms.size()):
		if rooms[room] == RunRules.Room.NORMAL and rooms[room - 1] != RunRules.Room.ELITE:
			possible.append(room)
	return possible


func _normal_offers(area: int, room: int) -> Array[DoorOffer]:
	var left: DoorOffer = _normal_offer(area, room, 0)
	if room == 0:
		return [left]
	var right: DoorOffer = _normal_offer(area, room, 1)
	if right.item == left.item and right.plant == left.plant:
		# Only the plant changes: rolling the item again would make runes more common.
		var random: RandomNumberGenerator = _run.room_random(area, room, 1, &"other_plant")
		var step: int = random.randi_range(1, _rules.plants.size() - 1)
		right.plant = _rules.plants[(_rules.plants.find(right.plant) + step) % _rules.plants.size()]
	var doors: Array[DoorOffer] = [left, right]
	if room in hard_rooms(area):
		doors[_run.room_random(area, room, 0, &"hard_side").randi_range(0, 1)].hard = true
	return doors


func _normal_offer(area: int, room: int, door: int) -> DoorOffer:
	var random: RandomNumberGenerator = _run.room_random(area, room, door, &"offer")
	var offer: DoorOffer = DoorOffer.new(RunRules.Room.NORMAL)
	offer.item = DoorOffer.Item.ARMOR if random.randf() < _rules.armor_share else DoorOffer.Item.RUNE
	offer.plant = _rules.plants[random.randi_range(0, _rules.plants.size() - 1)]
	return offer


func _elite_offers(area: int, room: int, elites: Array[StringName]) -> Array[DoorOffer]:
	var left: DoorOffer = DoorOffer.new(RunRules.Room.ELITE)
	if elites.is_empty():
		return [left]
	var random: RandomNumberGenerator = _run.room_random(area, room, 0, &"elites")
	var first: int = random.randi_range(0, elites.size() - 1)
	left.elite = elites[first]
	if elites.size() == 1:
		return [left]
	var right: DoorOffer = DoorOffer.new(RunRules.Room.ELITE)
	right.elite = elites[(first + random.randi_range(1, elites.size() - 1)) % elites.size()]
	return [left, right]

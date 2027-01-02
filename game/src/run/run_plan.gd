class_name RunPlan
extends RefCounted
## Everything a run seed decides: the order of the rooms, the zones, and the luck of every room.
## Areas, rooms and doors count from 0. Answers never depend on earlier questions or choices.

var _rules: RunRules
var _seed: int


func _init(rules: RunRules, run_seed: int) -> void:
	_rules = rules
	_seed = run_seed


## The rooms of an area, from the first fight to the boss.
func rooms(area: int) -> Array[RunRules.Room]:
	return _rules.rooms(_random([&"order", area]).randi_range(0, _rules.area_orders.size() - 1))


func first_zone() -> StringName:
	var zones: Array[StringName] = _rules.zones(0)
	return zones[_random([&"first_zone"]).randi_range(0, zones.size() - 1)]


## The two zones behind the doors after the boss of this area. Empty after the last one.
func next_zones(area: int) -> Array[StringName]:
	if area + 1 >= RunRules.AREAS:
		return []
	var zones: Array[StringName] = _rules.zones(area + 1)
	var random: RandomNumberGenerator = _random([&"next_zones", area])
	var left: int = random.randi_range(0, zones.size() - 1)
	var right: int = (left + random.randi_range(1, zones.size() - 1)) % zones.size()
	return [zones[left], zones[right]]


## Luck for what is decided once for a whole area.
func area_random(area: int, purpose: StringName) -> RandomNumberGenerator:
	return _random([&"area", area, purpose])


## Luck for the room behind one door. Each purpose, such as enemies or layout, has its own,
## so a change in one does not reshuffle the others.
func room_random(area: int, room: int, door: int, purpose: StringName) -> RandomNumberGenerator:
	return _random([&"room", area, room, door, purpose])


func _random(key: Array) -> RandomNumberGenerator:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = hash([_seed, key])
	return random

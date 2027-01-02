class_name LayoutPlan
extends RefCounted
## Decides which shape each fighting room of a run has. Both doors before a room lead to the same shape,
## so that the same shape never comes twice in a row, whatever the players choose.
## Areas, rooms and doors count from 0, as in RunPlan.

var _rules: LayoutRules
var _run: RunPlan
var _shapes: Array[Dictionary] = []


func _init(rules: LayoutRules, run: RunPlan) -> void:
	_rules = rules
	_run = run
	var last: int = -1
	for area: int in RunRules.AREAS:
		var random: RandomNumberGenerator = run.area_random(area, &"shapes")
		var rooms: Array[RunRules.Room] = run.rooms(area)
		var used: Array[RoomLayout.Shape] = []
		var by_room: Dictionary[int, RoomLayout.Shape] = {}
		for room: int in rooms.size():
			if rooms[room] not in [RunRules.Room.NORMAL, RunRules.Room.ELITE]:
				continue
			var free: Array[RoomLayout.Shape] = rules.shapes(area).filter(func(shape: RoomLayout.Shape) -> bool:
				return shape != last and used.count(shape) < rules.max_per_area)
			var chosen: RoomLayout.Shape = free[random.randi_range(0, free.size() - 1)]
			used.append(chosen)
			by_room[room] = chosen
			last = chosen
		_shapes.append(by_room)


## Only for normal and elite rooms.
func shape(area: int, room: int) -> RoomLayout.Shape:
	return _shapes[area][room]


## The floor plan behind one door. attempt: another number gives another plan of the same shape.
func layout(area: int, room: int, door: int, attempt: int = 0) -> RoomLayout:
	var random: RandomNumberGenerator = _run.room_random(area, room, door, &"layout")
	for i: int in attempt:
		random.seed = random.randi()
	return LayoutBuilder.build(shape(area, room), _rules, random)

class_name RoomFurnisher
extends RefCounted
## Puts the groups, the landmark, the cover, the plants and the item into a floor plan.

const _COVER_SIZES: Array[Vector2i] = [Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2), Vector2i(2, 2)]
## How many random places are tried for one group.
const _TRIES: int = 30
## How many random cells are looked at for the plants.
const _PLANT_TRIES: int = 600

var _layout: RoomLayout
var _rules: PlacementRules
var _passage: int
var _random: RandomNumberGenerator
var _entrance: Vector2
var _fits: PackedInt32Array
## The places in the empty room for a block of each size.
var _spots: Dictionary[Vector2i, Array] = {}


func _init(layout: RoomLayout, rules: PlacementRules, passage: int, random: RandomNumberGenerator) -> void:
	_layout = layout
	_rules = rules
	_passage = passage
	_random = random
	_entrance = RoomLayout.middle(layout.entrance.cell)
	_fits = layout.largest_squares()


## Null if it does not fit. lone_first: the first group is the closest one to the entrance.
func furnish(group_sizes: Array[int], has_elite: bool, lone_first: bool) -> RoomPlacement:
	var free: Array[Vector2] = _free_middles()
	if free.is_empty():
		return null
	for i: int in _rules.placements:
		var placement: RoomPlacement = _place_groups(free, group_sizes, has_elite, lone_first)
		if placement != null and _place_landmark(placement):
			_place_cover(placement)
			placement.item = _closest_floor(_layout.size / 2)
			_place_plants(placement)
			return placement
	return null


## Uses fixed places for the groups, from the closest to the farthest. The elite gets the last one.
func furnish_at(spots: Array[Vector2i], group_sizes: Array[int], has_elite: bool) -> RoomPlacement:
	var placement: RoomPlacement = RoomPlacement.new()
	placement.has_elite = has_elite
	for i: int in group_sizes.size():
		placement.centers.append(RoomLayout.middle(spots[i]))
		placement.groups.append(_members(placement.centers[i], group_sizes[i]))
	if has_elite:
		placement.centers.append(RoomLayout.middle(spots[spots.size() - 1]))
	_place_landmark(placement)
	placement.item = _closest_floor(_layout.size / 2)
	_place_plants(placement)
	return placement


## Cells far enough from the entrance with a free square around them that holds the free circle.
func _free_middles() -> Array[Vector2]:
	var width: int = 2 * _rules.clear_radius + 1
	var free: Array[Vector2] = []
	for y: int in range(width - 1, _layout.size.y):
		for x: int in range(width - 1, _layout.size.x):
			if _fits[y * _layout.size.x + x] >= width:
				var middle: Vector2 = RoomLayout.middle(Vector2i(x, y) - Vector2i.ONE * _rules.clear_radius)
				if middle.distance_to(_entrance) >= _rules.safe_distance:
					free.append(middle)
	return free


func _place_groups(
		free: Array[Vector2], group_sizes: Array[int], has_elite: bool, lone_first: bool) -> RoomPlacement:
	var placement: RoomPlacement = RoomPlacement.new()
	placement.has_elite = has_elite
	var elite: Vector2 = Vector2.ZERO
	if has_elite:
		# The elite waits deepest in the room, the others stand in front of it.
		elite = _of_two(free, true)
		free = free.filter(func(at: Vector2) -> bool: return at.distance_to(_entrance) < elite.distance_to(_entrance))
	for i: int in group_sizes.size():
		var at: Vector2 = Vector2.INF
		for attempt: int in _TRIES:
			if free.is_empty():
				return null
			var middle: Vector2 = free[_random.randi_range(0, free.size() - 1)]
			if lone_first and i == 0:
				middle = _of_two(free, false)
			var members: PackedVector2Array = _members(middle, group_sizes[i])
			if _keeps_distance(members, placement, elite):
				at = middle
				placement.groups.append(members)
				placement.centers.append(at)
				break
		if at == Vector2.INF:
			return null
		if lone_first and i == 0:
			free = free.filter(func(other: Vector2) -> bool:
				return other.distance_to(_entrance) > at.distance_to(_entrance))
	if has_elite:
		placement.centers.append(elite)
	return placement


## The farther or the closer one of two random places.
func _of_two(free: Array[Vector2], farther: bool) -> Vector2:
	var one: Vector2 = free[_random.randi_range(0, free.size() - 1)]
	var two: Vector2 = free[_random.randi_range(0, free.size() - 1)]
	return one if (one.distance_to(_entrance) > two.distance_to(_entrance)) == farther else two


func _members(middle: Vector2, amount: int) -> PackedVector2Array:
	if amount == 1:
		return [middle]
	var spread: float = _rules.pair_spread if amount == 2 else _rules.trio_spread
	var turn: float = _random.randf() * TAU
	var members: PackedVector2Array = []
	for i: int in amount:
		members.append(middle + Vector2.from_angle(turn + TAU * i / amount) * spread)
	return members


func _keeps_distance(members: PackedVector2Array, placement: RoomPlacement, elite: Vector2) -> bool:
	for enemy: Vector2 in members:
		if enemy.distance_to(_entrance) < _rules.safe_distance:
			return false
	if placement.has_elite and not PlacementCheck.are_apart(
			_layout, members, PackedVector2Array([elite]), _rules.group_distance):
		return false
	return placement.groups.all(func(other: PackedVector2Array) -> bool:
		return PlacementCheck.are_apart(_layout, members, other, _rules.group_distance))


func _place_landmark(placement: RoomPlacement) -> bool:
	var spots: Array[Rect2i] = _block_spots(placement, _rules.landmark_size)
	while not spots.is_empty():
		var spot: Rect2i = spots.pop_at(_random.randi_range(0, spots.size() - 1))
		var middle: Vector2 = Rect2(spot).get_center()
		if middle.distance_to(_entrance) >= _rules.landmark_distance and _layout.sees(_entrance, middle):
			_layout.block(spot)
			return true
	return false


func _place_cover(placement: RoomPlacement) -> void:
	for i: int in _random.randi_range(0, _rules.max_cover):
		var spots: Array[Rect2i] = _block_spots(placement, _COVER_SIZES[_random.randi_range(0, 3)])
		if not spots.is_empty():
			var spot: Rect2i = spots[_random.randi_range(0, spots.size() - 1)]
			# Cover must not hide the landmark.
			if not hides(Rect2(spot), _entrance, Rect2(_layout.blocks[0]).get_center()):
				_layout.block(spot)


## Whether the block is on the line between two points. Such a line always crosses one of its diagonals.
static func hides(block: Rect2, from: Vector2, to: Vector2) -> bool:
	var right_top: Vector2 = Vector2(block.end.x, block.position.y)
	var left_bottom: Vector2 = Vector2(block.position.x, block.end.y)
	return Geometry2D.segment_intersects_segment(from, to, block.position, block.end) is Vector2 \
		or Geometry2D.segment_intersects_segment(from, to, right_top, left_bottom) is Vector2


## Places for a block that leave a passage on all sides, and the free circles free.
func _block_spots(placement: RoomPlacement, size: Vector2i) -> Array[Rect2i]:
	if not _spots.has(size):
		_spots[size] = _find_spots(size)
	return (_spots[size] as Array[Rect2i]).filter(func(spot: Rect2i) -> bool:
		var around: Rect2i = spot.grow(_passage)
		for other: Rect2i in _layout.blocks:
			if other.intersects(around):
				return false
		for middle: Vector2 in placement.centers:
			if middle.distance_to(middle.clamp(Vector2(spot.position), Vector2(spot.end))) < _rules.clear_radius:
				return false
		return true)


## Level places with a passage on all sides. They do not touch a slope, so a block never changes where one
## can walk up.
func _find_spots(size: Vector2i) -> Array[Rect2i]:
	var spots: Array[Rect2i] = []
	var width: int = maxi(size.x, size.y) + 2 * _passage
	for y: int in range(width - 1, _layout.size.y):
		for x: int in range(width - 1, _layout.size.x):
			if _fits[y * _layout.size.x + x] < width:
				continue
			var spot: Rect2i = Rect2i(Vector2i(x, y) - Vector2i.ONE * (width - 1 - _passage), size)
			if _layout.is_level(spot.grow(1)):
				spots.append(spot)
	return spots


func _place_plants(placement: RoomPlacement) -> void:
	for attempt: int in _PLANT_TRIES:
		if placement.plants.size() == _rules.plant_spots:
			return
		var chosen: Vector2i = Vector2i(
			_random.randi_range(0, _layout.size.x - 1), _random.randi_range(0, _layout.size.y - 1))
		if not _layout.has_floor(chosen) or not _is_at_wall(chosen):
			continue
		var close: Callable = func(other: Vector2i) -> bool:
			return other.distance_to(chosen) < _rules.plant_distance
		if not close.call(placement.item) and not placement.plants.any(close) and not _layout.doorways().any(
				func(door: RoomLayout.Doorway) -> bool: return close.call(door.cell)):
			placement.plants.append(chosen)


## Objects on the floor do not count: plants grow only along the walls.
func _is_at_wall(cell: Vector2i) -> bool:
	for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if not _layout.has_floor(cell + step) and not _layout.has_block(cell + step):
			return true
	return false


func _closest_floor(to: Vector2i) -> Vector2i:
	for distance: int in maxi(_layout.size.x, _layout.size.y):
		for y: int in range(-distance, distance + 1):
			for x: int in range(-distance, distance + 1):
				if maxi(absi(x), absi(y)) == distance and _layout.has_floor(to + Vector2i(x, y)):
					return to + Vector2i(x, y)
	return _layout.entrance.cell

class_name RoomShape
extends RefCounted
## Turns a floor plan into few large pieces that can be built: slabs, slopes, walls, ruins and niches.
## All numbers are cells of the floor plan. Needs no scene.

## Niches are this wide and deep. They lie behind the walls, so they never take space from the room.
const NICHE: Vector2i = Vector2i(5, 2)

const _SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]


## A piece of level floor.
class Slab:
	var area: Rect2i
	var level: int


## A strip of floor one cell deep that climbs by one level. Where two meet in a corner, the higher one counts.
class Slope:
	var area: Rect2i
	## Of its lower side.
	var level: int
	## Towards its higher side.
	var up: Vector2i


## A straight stretch of wall, seen from the floor in front of it.
class Edge:
	## The floor cells along the wall.
	var area: Rect2i
	var level: int
	## From the floor into the wall.
	var outward: Vector2i
	## Whether this is the fallen wall, which is too broken to carry anything.
	var is_ruin: bool = false

	func length() -> int:
		return maxi(area.size.x, area.size.y)


## A hollow in a wall for something that belongs to the zone.
class Niche:
	var area: Rect2i
	var level: int
	var outward: Vector2i


var slabs: Array[Slab] = []
var slopes: Array[Slope] = []
var walls: Array[Rect2i] = []
## Cells of the fallen wall. It blocks the way and the view, but does not reach the vault.
var ruins: Array[Vector2i] = []
var edges: Array[Edge] = []
var niches: Array[Niche] = []
## Where level floor falls down without a slope, seen from above. The sides of ramps are not among them.
var ledges: Array[Edge] = []
var lowest: int = 0

var _layout: RoomLayout


func _init(room: GeneratedRoom, max_niches: int, random: RandomNumberGenerator) -> void:
	_layout = room.layout
	edges = _find_edges(func(cell: Vector2i, side: Vector2i) -> bool:
		return not _is_open(cell + side))
	ledges = _find_edges(func(cell: Vector2i, side: Vector2i) -> bool:
		return _layout.has_floor(cell + side) and _layout.level(cell) > _layout.level(cell + side) \
			and not _layout.is_joined(cell, cell + side) \
			and not _SIDES.any(func(way: Vector2i) -> bool: return _layout.climbs(cell, way)))
	_find_niches(max_niches, random)
	var inside: Rect2i = Rect2i(Vector2i.ZERO, _layout.size)
	var has_ruins: bool = _layout.shape == RoomLayout.Shape.BROKEN and not room.is_fallback
	for edge: Edge in edges:
		edge.is_ruin = has_ruins and inside.has_point(edge.area.position + edge.outward)
	var wall_cells: Dictionary[Vector2i, bool] = {}
	var levels: Dictionary[int, Dictionary] = {}
	var reach: int = NICHE.y + 2
	for y: int in range(-reach, _layout.size.y + reach):
		for x: int in range(-reach, _layout.size.x + reach):
			var cell: Vector2i = Vector2i(x, y)
			if _is_open(cell):
				levels.get_or_add(_layout.level(cell), {})[cell] = true
				lowest = mini(lowest, _layout.level(cell))
			elif has_ruins and inside.has_point(cell):
				ruins.append(cell)
				levels.get_or_add(0, {})[cell] = true
			elif _is_beside_open(cell):
				wall_cells[cell] = true
	for niche: Niche in niches:
		var slab: Slab = Slab.new()
		slab.area = niche.area
		slab.level = niche.level
		slabs.append(slab)
	for level: int in levels:
		for area: Rect2i in merge(levels[level]):
			var slab: Slab = Slab.new()
			slab.area = area
			slab.level = level
			slabs.append(slab)
	walls = merge(wall_cells)
	_find_slopes()


## Covers the cells with few rectangles that do not overlap.
static func merge(cells: Dictionary) -> Array[Rect2i]:
	var left: Dictionary = cells.duplicate()
	var found: Array[Rect2i] = []
	for cell: Vector2i in cells:
		if not left.has(cell):
			continue
		var area: Rect2i = Rect2i(cell, Vector2i.ONE)
		while left.has(Vector2i(area.end.x, cell.y)):
			area.size.x += 1
		while range(area.position.x, area.end.x).all(func(x: int) -> bool: return left.has(Vector2i(x, area.end.y))):
			area.size.y += 1
		for y: int in range(area.position.y, area.end.y):
			for x: int in range(area.position.x, area.end.x):
				left.erase(Vector2i(x, y))
		found.append(area)
	return found


## The stretches of a wall without doors and niches.
func free_parts(edge: Edge) -> Array[Edge]:
	var along: Vector2i = Vector2i(absi(edge.outward.y), absi(edge.outward.x))
	var parts: Array[Edge] = []
	var last: Edge = null
	for i: int in edge.length():
		var cell: Vector2i = edge.area.position + along * i
		if _is_in_niche(cell + edge.outward) or _is_at_door(cell, edge.outward):
			last = null
		elif last == null:
			last = Edge.new()
			last.area = Rect2i(cell, Vector2i.ONE)
			last.level = edge.level
			last.outward = edge.outward
			parts.append(last)
		else:
			last.area.size += along
	return parts


## A door and its frame are 3 cells wide.
func _is_at_door(cell: Vector2i, outward: Vector2i) -> bool:
	return _layout.doorways().any(func(door: RoomLayout.Doorway) -> bool:
		return door.direction == outward and Vector2(door.cell - cell).length() < 2.0)


func _is_open(cell: Vector2i) -> bool:
	return _layout.has_floor(cell) or _layout.has_block(cell)


func _is_beside_open(cell: Vector2i) -> bool:
	for y: int in range(-1, 2):
		for x: int in range(-1, 2):
			var near: Vector2i = cell + Vector2i(x, y)
			if _is_open(near) or _is_in_niche(near):
				return not _is_in_niche(cell)
	return false


func _is_in_niche(cell: Vector2i) -> bool:
	return niches.any(func(niche: Niche) -> bool: return niche.area.has_point(cell))


## Joins neighbouring cells with the same side and level. is_edge: whether a cell ends at that side.
func _find_edges(is_edge: Callable) -> Array[Edge]:
	var found: Array[Edge] = []
	for side: Vector2i in _SIDES:
		var along: Vector2i = Vector2i(absi(side.y), absi(side.x))
		var last: Edge = null
		for outer: int in (_layout.size.y if along.x == 1 else _layout.size.x):
			last = null
			for inner: int in (_layout.size.x if along.x == 1 else _layout.size.y):
				var cell: Vector2i = along * inner + (Vector2i.ONE - along) * outer
				if not _layout.has_floor(cell) or not is_edge.call(cell, side):
					last = null
					continue
				if last == null or last.level != _layout.level(cell):
					last = Edge.new()
					last.area = Rect2i(cell, Vector2i.ONE)
					last.level = _layout.level(cell)
					last.outward = side
					found.append(last)
				else:
					last.area.size += along
	return found


func _find_slopes() -> void:
	for edge: Edge in _find_edges(func(cell: Vector2i, side: Vector2i) -> bool:
			return _layout.climbs(cell, side)):
		var slope: Slope = Slope.new()
		slope.area = edge.area
		slope.level = edge.level
		slope.up = edge.outward
		slopes.append(slope)


func _find_niches(most: int, random: RandomNumberGenerator) -> void:
	var possible: Array[Niche] = []
	for edge: Edge in edges:
		var along: Vector2i = Vector2i(absi(edge.outward.y), absi(edge.outward.x))
		for start: int in range(1, edge.length() - NICHE.x):
			var niche: Niche = Niche.new()
			niche.level = edge.level
			niche.outward = edge.outward
			var first: Vector2i = edge.area.position + along * start + edge.outward
			niche.area = Rect2i(first, Vector2i.ONE).merge(
				Rect2i(first + along * (NICHE.x - 1) + edge.outward * (NICHE.y - 1), Vector2i.ONE))
			if _has_room(niche):
				possible.append(niche)
	while niches.size() < most and not possible.is_empty():
		var chosen: Niche = possible[random.randi_range(0, possible.size() - 1)]
		niches.append(chosen)
		possible = possible.filter(
			func(other: Niche) -> bool: return not other.area.grow(NICHE.x - 1).intersects(chosen.area))


## Around and behind the niche is at least one cell of wall, and no door is near.
func _has_room(niche: Niche) -> bool:
	var along: Vector2i = Vector2i(absi(niche.outward.y), absi(niche.outward.x))
	var behind: Rect2i = niche.area
	behind.position += niche.outward
	var needed: Rect2i = niche.area.merge(behind)
	needed = Rect2i(needed.position - along, needed.size + along * 2)
	for y: int in range(needed.position.y, needed.end.y):
		for x: int in range(needed.position.x, needed.end.x):
			if _is_open(Vector2i(x, y)):
				return false
	return not _layout.doorways().any(func(door: RoomLayout.Doorway) -> bool:
		return niche.area.grow(2).has_point(door.cell + door.direction))

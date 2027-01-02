class_name RoomLayout
extends RefCounted
## The floor plan of a room on a grid of one metre cells. x runs across, y runs away from the entrance.
## Cells outside the grid are wall.

enum Shape { HALL, BROKEN, CORNER, CROSS, GALLERY, PIT }

## Height of one level in metres. Neighbours that differ by one level are joined by a slope,
## a larger difference is a ledge.
const LEVEL: float = 0.5
const _SIGHT_STEP: float = 0.2

var shape: Shape
var size: Vector2i
## The two doors that lead on.
var exits: Array[Doorway] = []
var entrance: Doorway
## Where the third, smaller door of an event fits.
var side_exit: Doorway

## Objects that stand on the floor and cannot be walked through. The first one is the landmark.
var blocks: Array[Rect2i] = []

var _floor: PackedByteArray = []
var _levels: PackedInt32Array = []
## Whether any floor is not at height 0.
var _is_stepped: bool = false
## The sides each cell climbs to, one bit for each. Empty until somebody asks after a change.
var _slopes: PackedByteArray = []


## An opening in the wall.
class Doorway:
	extends RefCounted
	## The floor cell in front of it.
	var cell: Vector2i
	## Points out of the room.
	var direction: Vector2i

	func _init(at: Vector2i, towards: Vector2i) -> void:
		cell = at
		direction = towards


## Starts as solid wall.
func _init(room_shape: Shape, room_size: Vector2i) -> void:
	shape = room_shape
	size = room_size
	_floor.resize(size.x * size.y)
	_levels.resize(size.x * size.y)


## Every opening: the entrance, the exits and the side exit.
func doorways() -> Array[Doorway]:
	var all: Array[Doorway] = [entrance, side_exit]
	all.append_array(exits)
	return all


static func middle(cell: Vector2i) -> Vector2:
	return Vector2(cell) + Vector2.ONE * 0.5


func has_floor(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < size.x and cell.y < size.y and _floor[_index(cell)] == 1


## Height of a floor cell in levels.
func level(cell: Vector2i) -> int:
	return _levels[_index(cell)]


## Whether one can walk both ways between two neighbouring cells. Their floors have to meet along the
## whole side: from the side of a ramp one would bump into its edge.
func is_joined(a: Vector2i, b: Vector2i) -> bool:
	if not has_floor(a) or not has_floor(b):
		return false
	if not _is_stepped:
		return true
	_find_slopes()
	var from: int = _slopes[_index(a)]
	var to: int = _slopes[_index(b)]
	if from + to == 0:
		return level(a) == level(b)
	var side: Vector2i = b - a
	var along: Vector2i = Vector2i(side.y, side.x)
	for corner: Vector2i in [along, -along] as Array[Vector2i]:
		if level(a) + int(from & (_bit(side) | _bit(corner)) != 0) != level(b) + int(to & (_bit(-side) | _bit(corner)) != 0):
			return false
	return true


## Whether the floor of a cell climbs by one level towards this side. Ramps do not climb to their sides,
## and nothing climbs onto the side of a ramp.
func climbs(cell: Vector2i, side: Vector2i) -> bool:
	if not _is_stepped or not has_floor(cell):
		return false
	_find_slopes()
	return _slopes[_index(cell)] & _bit(side) != 0


## Height of the floor at a point, in metres.
func height(point: Vector2) -> float:
	var cell: Vector2i = Vector2i(point.floor())
	var inside: Vector2 = point - Vector2(cell)
	var climbed: float = 0.0
	if climbs(cell, Vector2i.RIGHT):
		climbed = maxf(climbed, inside.x)
	if climbs(cell, Vector2i.LEFT):
		climbed = maxf(climbed, 1.0 - inside.x)
	if climbs(cell, Vector2i.DOWN):
		climbed = maxf(climbed, inside.y)
	if climbs(cell, Vector2i.UP):
		climbed = maxf(climbed, 1.0 - inside.y)
	return (level(cell) + climbed) * LEVEL


func carve(area: Rect2i, at_level: int = 0) -> void:
	_fill(area, 1, at_level)


func wall_up(area: Rect2i) -> void:
	_fill(area, 0, 0)


## Puts an object on the floor.
func block(area: Rect2i) -> void:
	_slopes.clear()
	blocks.append(area)
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			_floor[y * size.x + x] = 0


func has_block(cell: Vector2i) -> bool:
	return blocks.any(func(area: Rect2i) -> bool: return area.has_point(cell))


## Whether nothing but sky is between two points, in metres. Ledges do not block the view.
## through: an object that does not count.
func sees(from: Vector2, to: Vector2, through: Rect2i = Rect2i()) -> bool:
	var steps: int = ceili(from.distance_to(to) / _SIGHT_STEP)
	for i: int in range(1, steps):
		var cell: Vector2i = Vector2i(from.lerp(to, float(i) / steps).floor())
		if not has_floor(cell) and not through.has_point(cell):
			return false
	return true


## Whether the circle around a point, in metres, has no wall, object or ledge in it.
func is_clear(around: Vector2, radius: float) -> bool:
	var first: Vector2i = Vector2i((around - Vector2.ONE * radius).floor())
	var last: Vector2i = Vector2i((around + Vector2.ONE * radius).floor())
	for y: int in range(first.y, last.y + 1):
		for x: int in range(first.x, last.x + 1):
			var cell: Vector2i = Vector2i(x, y)
			if around.distance_to(around.clamp(Vector2(cell), Vector2(cell + Vector2i.ONE))) >= radius:
				continue
			if not has_floor(cell):
				return false
			for step: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
				var next: Vector2i = cell + step
				var inside: bool = around.distance_to(
					around.clamp(Vector2(next), Vector2(next + Vector2i.ONE))) < radius
				if inside and not is_joined(cell, next):
					return false
	return true


## For each cell the width of the largest walkable square that ends there.
func largest_squares() -> PackedInt32Array:
	var fits: PackedInt32Array = []
	fits.resize(size.x * size.y)
	var opened: PackedByteArray = _joined_cells()
	for y: int in size.y:
		for x: int in size.x:
			var index: int = y * size.x + x
			if _floor[index] == 0:
				continue
			fits[index] = 1
			if x == 0 or y == 0:
				continue
			var left: int = index - 1
			var above: int = index - size.x
			var corner: int = above - 1
			if _floor[left] + _floor[above] + _floor[corner] < 3:
				continue
			if opened[index] == 3 and opened[left] & 2 != 0 and opened[above] & 1 != 0:
				fits[index] = 1 + mini(mini(fits[left], fits[above]), fits[corner])
	return fits


## For each cell: 1 if it is joined with the one on its left, plus 2 if with the one above.
func _joined_cells() -> PackedByteArray:
	var joined: PackedByteArray = []
	joined.resize(size.x * size.y)
	if not _is_stepped:
		joined.fill(3)
		return joined
	_find_slopes()
	for y: int in size.y:
		for x: int in size.x:
			var index: int = y * size.x + x
			if _floor[index] == 0:
				continue
			var cell: Vector2i = Vector2i(x, y)
			for way: int in 2:
				if (x if way == 0 else y) == 0:
					continue
				var other: int = index - (1 if way == 0 else size.x)
				# Without slopes the height decides. This is most of the room.
				var is_open: bool = _levels[index] == _levels[other]
				if _slopes[index] + _slopes[other] > 0:
					is_open = is_joined(cell, cell + (Vector2i.LEFT if way == 0 else Vector2i.UP))
				if is_open:
					joined[index] += 1 + way
	return joined


## Whether all cells of an area are at the same height.
func is_level(area: Rect2i) -> bool:
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			if level(Vector2i(x, y)) != level(area.position):
				return false
	return true


## Swaps left and right.
func mirror() -> void:
	_slopes.clear()
	for y: int in size.y:
		for x: int in size.x / 2:
			var left: int = y * size.x + x
			var right: int = y * size.x + size.x - 1 - x
			var is_floor: int = _floor[left]
			_floor[left] = _floor[right]
			_floor[right] = is_floor
			var left_level: int = _levels[left]
			_levels[left] = _levels[right]
			_levels[right] = left_level
	for door: Doorway in doorways():
		door.cell.x = size.x - 1 - door.cell.x
		door.direction.x = -door.direction.x


func _find_slopes() -> void:
	if not _slopes.is_empty():
		return
	_slopes.resize(size.x * size.y)
	for y: int in size.y:
		for x: int in size.x:
			var cell: Vector2i = Vector2i(x, y)
			if not has_floor(cell):
				continue
			for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN] as Array[Vector2i]:
				if not has_floor(cell + side) or level(cell + side) - level(cell) != 1:
					continue
				var along: Vector2i = Vector2i(side.y, side.x)
				if not (_is_ramp(cell, along) or _is_ramp(cell + side, along)):
					_slopes[_index(cell)] |= _bit(side)


static func _bit(side: Vector2i) -> int:
	if side.x != 0:
		return 1 if side.x < 0 else 2
	return 4 if side.y < 0 else 8


## Whether the floor goes steadily up or down through this cell.
func _is_ramp(cell: Vector2i, along: Vector2i) -> bool:
	if not has_floor(cell + along) or not has_floor(cell - along):
		return false
	var ahead: int = level(cell + along) - level(cell)
	return absi(ahead) == 1 and level(cell) - level(cell - along) == ahead


func _fill(area: Rect2i, is_floor: int, at_level: int) -> void:
	_is_stepped = _is_stepped or at_level != 0
	_slopes.clear()
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			_floor[y * size.x + x] = is_floor
			_levels[y * size.x + x] = at_level


func _index(cell: Vector2i) -> int:
	return cell.y * size.x + cell.x

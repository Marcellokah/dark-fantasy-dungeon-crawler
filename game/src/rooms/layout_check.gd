class_name LayoutCheck
extends RefCounted
## Names the rules a floor plan breaks.


static func problems(layout: RoomLayout, rules: LayoutRules) -> Array[String]:
	var found: Array[String] = []
	var size: Vector2i = layout.size
	if size.x < rules.smallest_room.x or size.y < rules.smallest_room.y \
			or size.x > rules.largest_room.x or size.y > rules.largest_room.y:
		found.append("size %s is not allowed" % size)
	for door: RoomLayout.Doorway in layout.doorways():
		if not layout.has_floor(door.cell) or layout.has_floor(door.cell + door.direction):
			found.append("the door at %s is not on a wall" % door.cell)
	var reached: PackedByteArray = reachable(layout, rules.passage)
	for y: int in size.y:
		for x: int in size.x:
			if layout.has_floor(Vector2i(x, y)) and reached[y * size.x + x] == 0:
				found.append("no passage of %d metres leads to %s" % [rules.passage, Vector2i(x, y)])
				return found
	return found


## Marks with 1 each cell a square of this width can cover when it is pushed in from the entrance.
static func reachable(layout: RoomLayout, width: int) -> PackedByteArray:
	var size: Vector2i = layout.size
	var fits: PackedInt32Array = _largest_squares(layout)
	var covered: PackedByteArray = []
	covered.resize(size.x * size.y)
	var seen: PackedByteArray = covered.duplicate()
	# A square is named by its last cell, the one with the largest x and y.
	var waiting: Array[Vector2i] = []
	for y: int in range(layout.entrance.cell.y, mini(layout.entrance.cell.y + width, size.y)):
		for x: int in range(layout.entrance.cell.x, mini(layout.entrance.cell.x + width, size.x)):
			if fits[y * size.x + x] >= width:
				waiting.append(Vector2i(x, y))
				seen[y * size.x + x] = 1
	while not waiting.is_empty():
		var last: Vector2i = waiting.pop_back()
		for y: int in range(last.y - width + 1, last.y + 1):
			for x: int in range(last.x - width + 1, last.x + 1):
				covered[y * size.x + x] = 1
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = last + step
			if next.x < 0 or next.y < 0 or next.x >= size.x or next.y >= size.y:
				continue
			var index: int = next.y * size.x + next.x
			if seen[index] == 0 and fits[index] >= width:
				seen[index] = 1
				waiting.append(next)
	return covered


## For each cell the width of the largest walkable square that ends there.
static func _largest_squares(layout: RoomLayout) -> PackedInt32Array:
	var size: Vector2i = layout.size
	var fits: PackedInt32Array = []
	fits.resize(size.x * size.y)
	for y: int in size.y:
		for x: int in size.x:
			var cell: Vector2i = Vector2i(x, y)
			if not layout.has_floor(cell):
				continue
			var index: int = y * size.x + x
			fits[index] = 1
			var left: Vector2i = cell + Vector2i.LEFT
			var above: Vector2i = cell + Vector2i.UP
			var corner: Vector2i = left + Vector2i.UP
			if layout.is_joined(cell, left) and layout.is_joined(cell, above) \
					and layout.is_joined(corner, left) and layout.is_joined(corner, above):
				fits[index] = 1 + mini(mini(fits[index - 1], fits[index - size.x]), fits[index - size.x - 1])
	return fits

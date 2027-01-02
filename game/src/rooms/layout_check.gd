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
		elif not _has_width(layout, door, rules.passage):
			found.append("the wall around the door at %s is too short" % door.cell)
	var reached: PackedByteArray = reachable(layout, rules.passage)
	for y: int in size.y:
		for x: int in size.x:
			if layout.has_floor(Vector2i(x, y)) and reached[y * size.x + x] == 0:
				found.append("no passage of %d metres leads to %s" % [rules.passage, Vector2i(x, y)])
				return found
	return found


## Whether the straight wall around a door is as wide as a passage. The door is never right in its corner.
static func _has_width(layout: RoomLayout, door: RoomLayout.Doorway, width: int) -> bool:
	var along: Vector2i = Vector2i(absi(door.direction.y), absi(door.direction.x))
	var sides: Array[int] = [0, 0]
	for side: int in 2:
		var cell: Vector2i = door.cell + along * (side * 2 - 1)
		while sides[side] < width and layout.has_floor(cell) and not layout.has_floor(cell + door.direction):
			sides[side] += 1
			cell += along * (side * 2 - 1)
	return sides[0] > 0 and sides[1] > 0 and sides[0] + 1 + sides[1] >= width


## Marks with 1 each cell a square of this width can cover when it is pushed in from the entrance.
static func reachable(layout: RoomLayout, width: int) -> PackedByteArray:
	var size: Vector2i = layout.size
	var fits: PackedInt32Array = layout.largest_squares()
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
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = last + step
			if next.x < 0 or next.y < 0 or next.x >= size.x or next.y >= size.y:
				continue
			var index: int = next.y * size.x + next.x
			if seen[index] == 0 and fits[index] >= width:
				seen[index] = 1
				waiting.append(next)
	# A cell is covered if a square ends at most width - 1 cells to the right and below.
	var below: PackedInt32Array = []
	below.resize(size.x)
	below.fill(width)
	for y: int in range(size.y - 1, -1, -1):
		var right: int = width
		for x: int in range(size.x - 1, -1, -1):
			below[x] = 0 if seen[y * size.x + x] == 1 else below[x] + 1
			right = 0 if below[x] < width else right + 1
			if right < width:
				covered[y * size.x + x] = 1
	return covered

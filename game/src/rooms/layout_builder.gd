class_name LayoutBuilder
extends RefCounted
## Draws the six floor plans.

const _BACK: Vector2i = Vector2i(0, -1)
const _AHEAD: Vector2i = Vector2i(0, 1)
const _LEFT: Vector2i = Vector2i(-1, 0)
const _RIGHT: Vector2i = Vector2i(1, 0)


static func build(shape: RoomLayout.Shape, rules: LayoutRules, random: RandomNumberGenerator) -> RoomLayout:
	var smallest: Vector2i = rules.smallest[shape]
	var largest: Vector2i = rules.largest[shape]
	var size: Vector2i = Vector2i(
		random.randi_range(smallest.x, largest.x), random.randi_range(smallest.y, largest.y))
	var layout: RoomLayout = RoomLayout.new(shape, size)
	match shape:
		RoomLayout.Shape.HALL:
			_hall(layout, rules)
		RoomLayout.Shape.BROKEN:
			_broken(layout, rules, random)
		RoomLayout.Shape.CORNER:
			_corner(layout, rules, random)
		RoomLayout.Shape.CROSS:
			_cross(layout, rules, random)
		RoomLayout.Shape.GALLERY:
			_gallery(layout, rules, random)
		RoomLayout.Shape.PIT:
			_pit(layout, rules)
	if random.randi_range(0, 1) == 1:
		layout.mirror()
	return layout


## An empty rectangle.
static func plain(shape: RoomLayout.Shape, size: Vector2i) -> RoomLayout:
	var layout: RoomLayout = RoomLayout.new(shape, size)
	_open_room(layout)
	return layout


## Two rows of pillars. The gaps between the rows are wide enough to fight in.
static func _hall(layout: RoomLayout, rules: LayoutRules) -> void:
	_open_room(layout)
	var y: int = rules.passage
	while y + rules.pillar_size.y + rules.passage <= layout.size.y:
		for x: int in [rules.passage, layout.size.x - rules.passage - rules.pillar_size.x]:
			layout.wall_up(Rect2i(Vector2i(x, y), rules.pillar_size))
		y += rules.pillar_step


## A fallen wall across the middle, with a gap in each half.
static func _broken(layout: RoomLayout, rules: LayoutRules, random: RandomNumberGenerator) -> void:
	_open_room(layout)
	@warning_ignore("integer_division")
	var middle: int = layout.size.y / 2 + random.randi_range(-rules.broken_wall_shift, rules.broken_wall_shift)
	layout.wall_up(Rect2i(0, middle, layout.size.x, rules.broken_wall_depth))
	@warning_ignore("integer_division")
	var half: int = layout.size.x / 2
	for start: int in [0, half]:
		var gap: int = random.randi_range(rules.gap_width.x, rules.gap_width.y)
		var x: int = start + random.randi_range(1, half - gap - 1)
		layout.carve(Rect2i(x, middle, gap, rules.broken_wall_depth))


## Shaped like an L: the far half is out of sight from the entrance.
static func _corner(layout: RoomLayout, rules: LayoutRules, random: RandomNumberGenerator) -> void:
	var size: Vector2i = layout.size
	var near: int = random.randi_range(rules.corner_width.x, rules.corner_width.y)
	var far: int = random.randi_range(rules.corner_width.x, rules.corner_width.y)
	layout.carve(Rect2i(0, 0, near, size.y))
	layout.carve(Rect2i(0, size.y - far, size.x, far))
	@warning_ignore("integer_division")
	layout.entrance = RoomLayout.Doorway.new(Vector2i(near / 2, 0), _BACK)
	layout.exits = [
		RoomLayout.Doorway.new(Vector2i(size.x - 1, size.y - far + 2), _RIGHT),
		RoomLayout.Doorway.new(Vector2i(size.x - 1, size.y - 3), _RIGHT),
	]
	@warning_ignore("integer_division")
	layout.side_exit = RoomLayout.Doorway.new(Vector2i(size.x / 2, size.y - 1), _AHEAD)


## Four arms around an open middle. Each arm has one door.
static func _cross(layout: RoomLayout, rules: LayoutRules, random: RandomNumberGenerator) -> void:
	var size: Vector2i = layout.size
	var along: int = random.randi_range(rules.arm_width.x, rules.arm_width.y)
	var across: int = random.randi_range(rules.arm_width.x, rules.arm_width.y)
	@warning_ignore("integer_division")
	var corner: Vector2i = Vector2i((size.x - along) / 2, (size.y - across) / 2)
	layout.carve(Rect2i(corner.x, 0, along, size.y))
	layout.carve(Rect2i(0, corner.y, size.x, across))
	@warning_ignore("integer_division")
	var middle: Vector2i = corner + Vector2i(along, across) / 2
	layout.entrance = RoomLayout.Doorway.new(Vector2i(middle.x, 0), _BACK)
	layout.exits = [
		RoomLayout.Doorway.new(Vector2i(0, middle.y), _LEFT),
		RoomLayout.Doorway.new(Vector2i(size.x - 1, middle.y), _RIGHT),
	]
	layout.side_exit = RoomLayout.Doorway.new(Vector2i(middle.x, size.y - 1), _AHEAD)


## A raised walk along the walls, with a wide platform at the far end. Two slopes lead down to the floor, one from each long side.
static func _gallery(layout: RoomLayout, rules: LayoutRules, random: RandomNumberGenerator) -> void:
	_open_room(layout, rules.gallery_height)
	var walk: int = rules.passage
	var inner: Rect2i = Rect2i(Vector2i.ZERO, layout.size).grow(-walk)
	# Groups of enemies fit onto the platform as well as onto the floor.
	inner.size.y -= rules.gallery_platform - walk
	layout.carve(inner)
	for x_side: int in 2:
		# A passage stays free on both sides of the slope.
		var y: int = random.randi_range(inner.position.y + walk, inner.end.y - 2 * walk)
		for step: int in range(1, rules.gallery_height):
			var x: int = inner.position.x + step - 1 if x_side == 0 else inner.end.x - step
			layout.carve(Rect2i(x, y, 1, walk), rules.gallery_height - step)


## Each ring inside the rim is one level deeper, down to the bottom.
static func _pit(layout: RoomLayout, rules: LayoutRules) -> void:
	_open_room(layout)
	for depth: int in range(1, rules.pit_depth + 1):
		layout.carve(Rect2i(Vector2i.ZERO, layout.size).grow(1 - rules.passage - depth), -depth)


## A rectangle with the entrance at one end and the two exits at the other.
static func _open_room(layout: RoomLayout, level: int = 0) -> void:
	var size: Vector2i = layout.size
	layout.carve(Rect2i(Vector2i.ZERO, size), level)
	@warning_ignore("integer_division")
	layout.entrance = RoomLayout.Doorway.new(Vector2i(size.x / 2, 0), _BACK)
	@warning_ignore("integer_division")
	layout.exits = [
		RoomLayout.Doorway.new(Vector2i(size.x / 4, size.y - 1), _AHEAD),
		RoomLayout.Doorway.new(Vector2i(size.x - 1 - size.x / 4, size.y - 1), _AHEAD),
	]
	@warning_ignore("integer_division")
	layout.side_exit = RoomLayout.Doorway.new(Vector2i(size.x - 1, size.y * 3 / 4), _RIGHT)

class_name PlacementCheck
extends RefCounted
## Names the rules a furnished room breaks.


static func problems(layout: RoomLayout, placement: RoomPlacement, rules: PlacementRules) -> Array[String]:
	var found: Array[String] = []
	var entrance: Vector2 = RoomLayout.middle(layout.entrance.cell)
	var everyone: Array[PackedVector2Array] = placement.groups.duplicate()
	if placement.has_elite:
		everyone.append(PackedVector2Array([placement.elite()]))
	for i: int in everyone.size():
		for enemy: Vector2 in everyone[i]:
			if not layout.has_floor(Vector2i(enemy.floor())):
				found.append("an enemy of group %d stands in a wall" % i)
			if enemy.distance_to(entrance) < rules.safe_distance:
				found.append("group %d is too close to the entrance" % i)
		if not layout.is_clear(placement.centers[i], rules.clear_radius):
			found.append("group %d has no free space" % i)
		for other: int in i:
			if not are_apart(layout, everyone[i], everyone[other], rules.group_distance):
				found.append("groups %d and %d are too close" % [other, i])
	if layout.blocks.is_empty():
		found.append("there is no landmark")
	elif not layout.sees(entrance, Rect2(layout.blocks[0]).get_center(), layout.blocks[0]):
		found.append("the landmark cannot be seen from the entrance")
	for area: Rect2i in layout.blocks:
		if not layout.is_level(area):
			found.append("the object at %s stands on a slope" % area.position)
	if placement.item in placement.plants:
		found.append("a plant grows where the item appears")
	for cell: Vector2i in placement.plants + [placement.item]:
		if not layout.has_floor(cell):
			found.append("the spot at %s is in a wall" % cell)
	return found


## Whether all enemies of two groups keep the distance or have a wall between them.
static func are_apart(
		layout: RoomLayout, group: PackedVector2Array, other: PackedVector2Array, distance: float) -> bool:
	for enemy: Vector2 in group:
		for neighbour: Vector2 in other:
			if enemy.distance_to(neighbour) < distance and layout.sees(enemy, neighbour):
				return false
	return true

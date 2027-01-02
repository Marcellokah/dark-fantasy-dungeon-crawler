class_name Encounter
extends RefCounted
## The enemies of one room, without the elite. The elite stands apart and has its own reward.

var enemies: Array[EnemyKind] = []
## The first enemies form the first group, and so on. The first group is met first.
var group_sizes: Array[int] = []
## Experience and embers for each enemy, in the same order.
var rewards: Array[int] = []


func points() -> int:
	var total: int = 0
	for kind: EnemyKind in enemies:
		total += kind.points
	return total

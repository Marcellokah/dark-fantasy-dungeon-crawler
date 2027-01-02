class_name PlantPouch
extends RefCounted
## The plants a player carries, without a limit.

signal changed

var _counts: Dictionary[Plant, int] = {}


func count(plant: Plant) -> int:
	return _counts.get(plant, 0)


func add(plant: Plant, amount: int = 1) -> void:
	_counts[plant] = count(plant) + amount
	changed.emit()


## Takes all of them or, when there are too few, none. Returns whether it took them.
func take(plant: Plant, amount: int = 1) -> bool:
	if count(plant) < amount:
		return false
	_counts[plant] -= amount
	changed.emit()
	return true


## Loses all of them, as at the end of a run.
func clear() -> void:
	_counts.clear()
	changed.emit()

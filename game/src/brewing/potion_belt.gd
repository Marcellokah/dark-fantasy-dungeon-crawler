class_name PotionBelt
extends RefCounted
## The brewed potions within reach and the chosen one. A potion is known by its plant.

signal changed

## The potion that will be drunk next. Null while the belt is empty.
var selected: Plant = null

var _rules: BrewingRules
var _slots: Array[Plant] = []


func _init(rules: BrewingRules) -> void:
	_rules = rules


func size() -> int:
	return _slots.size()


func count(plant: Plant) -> int:
	return _slots.count(plant)


func is_full() -> bool:
	return _slots.size() >= _rules.belt_slots


## Returns false when there is no free slot.
func add(plant: Plant) -> bool:
	if is_full():
		return false
	_slots.append(plant)
	if selected == null:
		selected = plant
	changed.emit()
	return true


## Removes one potion. When the chosen kind runs out, the next kind becomes the chosen one.
func take(plant: Plant) -> bool:
	# The last one of its kind goes, so the order of the kinds stays.
	var slot: int = _slots.rfind(plant)
	if slot < 0:
		return false
	var following: Plant = _kind_after(plant)
	_slots.remove_at(slot)
	if selected == plant and not _slots.has(plant):
		selected = following if following != plant else null
	changed.emit()
	return true


## Loses all of them, as at the end of a run.
func clear() -> void:
	_slots.clear()
	selected = null
	changed.emit()


func select_next() -> void:
	if selected == null:
		return
	selected = _kind_after(selected)
	changed.emit()


## The same kind again when there is no other.
func _kind_after(plant: Plant) -> Plant:
	var kinds: Array[Plant] = []
	for potion: Plant in _slots:
		if not kinds.has(potion):
			kinds.append(potion)
	return kinds[(kinds.find(plant) + 1) % kinds.size()]

class_name Inventory
extends RefCounted
## What one player carries: the items in the grid and the worn ones, whose modifiers it keeps on the
## stat sheet. Every action happens completely or not at all, so a refused item stays where it was.
##
## A slot is a number: the four armor slots are the ItemBase.Kind values, the rune slots follow them
## from ItemBase.Kind.RUNE on. The weapon is chosen for the whole run, so it is not an item here.

## Emitted once after every action that changed something.
signal changed
## Emitted when an action was refused, for the message on the screen.
signal refused(item: GameItem, problem: Problem)
## Emitted when an item leaves for the floor.
signal dropped(item: GameItem)

enum Problem { NONE, NO_ROOM, OUTSIDE_GRID, CELLS_TAKEN, WRONG_SLOT, NOT_CARRIED, ALREADY_CARRIED }

const NO_SLOT: int = -1
## One source for everything worn: any swap is then a single step, so it cannot cost health halfway.
const STAT_SOURCE: StringName = &"equipment"

var _sheet: StatSheet
var _grid: ItemGrid
## The item in each slot, null where it is empty.
var _worn: Array[GameItem] = []


func _init(sheet: StatSheet, rules: InventoryRules = InventoryRules.new()) -> void:
	_sheet = sheet
	_grid = ItemGrid.new(rules.grid_size)
	_worn.resize(ItemBase.Kind.RUNE + rules.rune_slots)


func grid_size() -> Vector2i:
	return _grid.size


func grid_items() -> Array[GameItem]:
	return _grid.items()


## The top left cell of an item in the grid, or ItemGrid.NOWHERE.
func cell_of(item: GameItem) -> Vector2i:
	return _grid.cell_of(item)


## The item covering this cell of the grid, or null.
func item_at(cell: Vector2i) -> GameItem:
	return _grid.item_at(cell)


func slot_count() -> int:
	return _worn.size()


## What fits in the slot.
func slot_kind(slot: int) -> ItemBase.Kind:
	return mini(slot, ItemBase.Kind.RUNE) as ItemBase.Kind


## The item in the slot, or null.
func worn(slot: int) -> GameItem:
	return _worn[slot]


func worn_items() -> Array[GameItem]:
	return _worn.filter(func(item: GameItem) -> bool: return item != null)


## The slot where the item is worn, or NO_SLOT.
func slot_of(item: GameItem) -> int:
	return NO_SLOT if item == null else _worn.find(item)


func carries(item: GameItem) -> bool:
	return _grid.has(item) or slot_of(item) != NO_SLOT


## Where equip() puts the item: where it is already worn, else the first empty slot of its kind, else
## the first one. NO_SLOT when nothing of its kind can be worn. Also tells what to compare it with.
func best_slot(item: GameItem) -> int:
	if slot_of(item) != NO_SLOT:
		return slot_of(item)
	var first: int = NO_SLOT
	for slot: int in _worn.size():
		if slot_kind(slot) != item.base.kind:
			continue
		if _worn[slot] == null:
			return slot
		if first == NO_SLOT:
			first = slot
	return first


func pick_up_problem(item: GameItem) -> Problem:
	if carries(item):
		return Problem.ALREADY_CARRIED
	return _room_problem(item)


## Why the carried item cannot lie with its top left corner on this cell.
func move_problem(item: GameItem, cell: Vector2i) -> Problem:
	if not carries(item):
		return Problem.NOT_CARRIED
	if not _grid.is_inside(item, cell):
		return Problem.OUTSIDE_GRID
	if _grid.is_blocked(item, cell):
		return Problem.CELLS_TAKEN
	return Problem.NONE


func equip_problem(item: GameItem, slot: int) -> Problem:
	if not carries(item):
		return Problem.NOT_CARRIED
	if slot < 0 or slot >= _worn.size() or slot_kind(slot) != item.base.kind:
		return Problem.WRONG_SLOT
	var old: GameItem = _worn[slot]
	if old != null and _grid.has(item) and _room_after_swap(old, item) == ItemGrid.NOWHERE:
		return Problem.NO_ROOM
	return Problem.NONE


func unequip_problem(item: GameItem) -> Problem:
	if slot_of(item) == NO_SLOT:
		return Problem.NOT_CARRIED
	return _room_problem(item)


## Takes an item from the floor into the grid. Returns false when it has to stay there.
func pick_up(item: GameItem) -> bool:
	if _refuse(item, pick_up_problem(item)):
		return false
	_grid.place(item, _grid.find_room(item))
	changed.emit()
	return true


## Puts a carried item on this cell of the grid, also when it was worn.
func move(item: GameItem, cell: Vector2i) -> bool:
	if _refuse(item, move_problem(item, cell)):
		return false
	_grid.place(item, cell)
	_take_off(item)
	changed.emit()
	return true


## Wears the item in its best slot.
func equip(item: GameItem) -> bool:
	if not carries(item):
		_refuse(item, Problem.NOT_CARRIED)
		return false
	return equip_at(item, best_slot(item))


## Wears a carried item in this slot. The item that was there goes to the grid, or to the other slot
## when a rune was moved between two slots.
func equip_at(item: GameItem, slot: int) -> bool:
	if _refuse(item, equip_problem(item, slot)):
		return false
	var old: GameItem = _worn[slot]
	if old == item:
		return true
	if _grid.has(item):
		var room: Vector2i = ItemGrid.NOWHERE if old == null else _room_after_swap(old, item)
		_grid.remove(item)
		if old != null:
			_grid.place(old, room)
	else:
		_worn[slot_of(item)] = old
	_worn[slot] = item
	_update_stats()
	changed.emit()
	return true


## Takes the item off into the first free place of the grid.
func unequip(item: GameItem) -> bool:
	if _refuse(item, unequip_problem(item)):
		return false
	return move(item, _grid.find_room(item))


## Throws a carried item on the floor, from the grid or from its slot.
func drop(item: GameItem) -> bool:
	if _refuse(item, Problem.NONE if carries(item) else Problem.NOT_CARRIED):
		return false
	_grid.remove(item)
	_take_off(item)
	changed.emit()
	dropped.emit(item)
	return true


## Loses everything, as at the end of a run. Nothing falls on the floor.
func clear() -> void:
	_grid.clear()
	_worn.fill(null)
	_update_stats()
	changed.emit()


func _room_problem(item: GameItem) -> Problem:
	return Problem.NO_ROOM if _grid.find_room(item) == ItemGrid.NOWHERE else Problem.NONE


## Where the old item goes when the new one leaves the grid: to the place of the new one if it can.
func _room_after_swap(old: GameItem, new: GameItem) -> Vector2i:
	var cell: Vector2i = _grid.cell_of(new)
	if _grid.is_inside(old, cell) and not _grid.is_blocked(old, cell, new):
		return cell
	return _grid.find_room(old, new)


func _take_off(item: GameItem) -> void:
	var slot: int = slot_of(item)
	if slot != NO_SLOT:
		_worn[slot] = null
		_update_stats()


func _update_stats() -> void:
	var modifiers: Array[StatModifier] = []
	for item: GameItem in worn_items():
		modifiers.append_array(item.modifiers())
	_sheet.add(STAT_SOURCE, modifiers)


## Reports a problem. Returns whether there was one.
func _refuse(item: GameItem, problem: Problem) -> bool:
	if problem == Problem.NONE:
		return false
	refused.emit(item, problem)
	return true

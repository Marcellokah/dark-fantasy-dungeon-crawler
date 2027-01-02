class_name ItemGrid
extends RefCounted
## Which item lies where in the backpack. Cells count from the top left corner, and an item is
## known by its top left cell. Players use Inventory, which also knows the worn items.

const NOWHERE: Vector2i = Vector2i(-1, -1)

var size: Vector2i

var _cells: Dictionary[GameItem, Vector2i] = {}


func _init(grid_size: Vector2i) -> void:
	size = grid_size


func items() -> Array[GameItem]:
	return _cells.keys()


func has(item: GameItem) -> bool:
	return _cells.has(item)


func cell_of(item: GameItem) -> Vector2i:
	return _cells.get(item, NOWHERE)


## The item covering this cell, or null.
func item_at(cell: Vector2i) -> GameItem:
	for item: GameItem in _cells:
		if _area(item, _cells[item]).has_point(cell):
			return item
	return null


func is_inside(item: GameItem, cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, size).encloses(_area(item, cell))


## Whether the item would cover another one. It never collides with itself, nor with the ignored
## item, which is about to leave.
func is_blocked(item: GameItem, cell: Vector2i, ignored: GameItem = null) -> bool:
	for other: GameItem in _cells:
		if other != item and other != ignored and _area(other, _cells[other]).intersects(_area(item, cell)):
			return true
	return false


## The first cell where the item fits, row by row, or NOWHERE.
func find_room(item: GameItem, ignored: GameItem = null) -> Vector2i:
	for y: int in size.y:
		for x: int in size.x:
			var cell: Vector2i = Vector2i(x, y)
			if is_inside(item, cell) and not is_blocked(item, cell, ignored):
				return cell
	return NOWHERE


## Puts the item down or moves it. The caller has checked that it fits.
func place(item: GameItem, cell: Vector2i) -> void:
	_cells[item] = cell


func remove(item: GameItem) -> void:
	_cells.erase(item)


func clear() -> void:
	_cells.clear()


func _area(item: GameItem, cell: Vector2i) -> Rect2i:
	return Rect2i(cell, item.base.size)

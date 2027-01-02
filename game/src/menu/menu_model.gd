class_name MenuModel
extends RefCounted
## Which menu items exist, which can be chosen, and in what order.

enum Item { CONTINUE, NEW_GAME, JOIN_FRIEND, SETTINGS, QUIT }


static func items(save: SaveGame.Status) -> Array[Item]:
	var all: Array[Item] = [Item.NEW_GAME, Item.JOIN_FRIEND, Item.SETTINGS, Item.QUIT]
	if save != SaveGame.Status.NONE:
		all.push_front(Item.CONTINUE)
	return all


static func is_enabled(item: Item, save: SaveGame.Status) -> bool:
	match item:
		Item.CONTINUE:
			return save == SaveGame.Status.VALID
		Item.JOIN_FRIEND:
			return false
	return true


static func default_item(save: SaveGame.Status) -> Item:
	return Item.CONTINUE if save == SaveGame.Status.VALID else Item.NEW_GAME


## The next item that can be chosen, wrapping around at both ends.
static func step(from: Item, direction: int, save: SaveGame.Status) -> Item:
	var all: Array[Item] = items(save)
	var index: int = all.find(from)
	for i: int in all.size():
		index = posmod(index + signi(direction), all.size())
		if is_enabled(all[index], save):
			return all[index]
	return from

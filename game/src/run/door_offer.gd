class_name DoorOffer
extends RefCounted
## What the carvings of one door promise.

enum Item { NONE, ARMOR, RUNE }

var room: RunRules.Room
## Only normal rooms show an item and a plant.
var item: Item = Item.NONE
var plant: StringName = &""
var hard: bool = false
## Who waits behind the door of an elite room.
var elite: StringName = &""


func _init(leads_to: RunRules.Room) -> void:
	room = leads_to

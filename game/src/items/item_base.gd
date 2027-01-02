class_name ItemBase
extends Resource
## What every item of one sort shares: a piece of armor or a rune. Read only, all items point to the same one.

enum Kind { HELMET, CHESTPLATE, LEGGINGS, BOOTS, RUNE }

@export var id: StringName = &""
@export var kind: Kind = Kind.HELMET
@export var display_name: String = ""
## What a rune does to the weapon. Empty for armor.
@export_multiline var description: String = ""
## Columns and rows in the inventory grid.
@export var size: Vector2i = Vector2i.ONE
## Defence in the first area.
@export_range(0.0, 100.0) var defence: float = 0.0

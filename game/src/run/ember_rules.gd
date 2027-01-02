class_name EmberRules
extends Resource
## The tunable numbers of what embers can buy in a rest room.

## One step of each upgrade, in the order of the price list. GameItem.modifier_text() makes the text of it.
@export var upgrades: Array[StatModifier] = []
@export_range(0, 1000) var first_price: int = 50
## Every purchase makes the next one this much more expensive, whichever it is.
@export_range(0, 1000) var price_step: int = 10
## How often the same upgrade can be bought.
@export_range(1, 100) var max_steps: int = 5

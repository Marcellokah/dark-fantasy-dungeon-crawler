class_name ItemRules
extends Resource
## The tunable numbers and the contents of random items.

enum Rarity { COMMON, UNCOMMON, RARE, LEGENDARY }

## How often a random item is armor. The rest are runes.
@export_range(0.0, 1.0, 0.01) var armor_share: float = 0.7
## How often each rarity happens, from common to legendary. Only their ratio matters.
@export var rarity_weights: PackedFloat32Array = [60.0, 25.0, 12.0, 3.0]
## Properties on an item of each rarity. Legendary ones also get a unique effect.
@export var property_counts: PackedInt32Array = [0, 1, 2, 2]
## Armor defence is multiplied by this in each area.
@export var area_defence: PackedFloat32Array = [1.0, 1.5, 2.0]
@export var armor: Array[ItemBase] = []
@export var runes: Array[ItemBase] = []
## Every property an item can have. An item never gets the same one twice.
@export var properties: Array[StatModifier] = []
@export var legendary_effects: Array[LegendaryEffect] = []

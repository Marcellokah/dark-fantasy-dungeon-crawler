class_name Plant
extends Resource
## One of the plants found in a run, with the food and the potion made of it. Brewed potions and eaten
## foods are known by their plant, because each plant makes exactly one of both.

@export var id: StringName = &""
@export var display_name: String = ""

@export_group("Food")
@export var food_name: String = ""
## They last until the next rest room.
@export var food_modifiers: Array[StatModifier] = []

@export_group("Potion")
@export var potion_name: String = ""
## How long the potion works. Zero means that everything happens at once.
@export_range(0.0, 120.0, 0.1, "suffix:s") var potion_seconds: float = 0.0
@export var potion_modifiers: Array[StatModifier] = []
## The share of the maximum health given back evenly over potion_seconds.
@export_range(0.0, 1.0, 0.01) var heal_share: float = 0.0
## Whether every skill can be used again at once.
@export var readies_skills: bool = false

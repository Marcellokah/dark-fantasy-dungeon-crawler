class_name HubRules
extends Resource
## The tunable numbers of what the Hub remembers, and the places on its trophy wall.

@export var roster: CharacterRoster
## Who stands in the Hub at the very first start.
@export var first_hero: CharacterData

@export_group("Trophies")
## File names in res://assets/zones/, in the order of their places on the wall. Each boss has one place.
@export var zones: Array[StringName] = []
## Burning at the first start, without the candles of the altar.
@export_range(0, 100) var first_candles: int = 12
@export_range(0, 20) var candles_per_trophy: int = 5

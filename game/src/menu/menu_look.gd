class_name MenuLook
extends ZoneLook
## Colors of the campfire menu. Wall is the rock of the cliff, floor_tones is the ground at the fire.

@export_group("Menu surfaces")
## Mountains, viaduct and cathedral.
@export var far_stone: PackedColorArray = []
@export var wood: PackedColorArray = []
@export var steel: PackedColorArray = []
@export var cloth: PackedColorArray = []
@export var leather: PackedColorArray = []
@export var gold: PackedColorArray = []
@export_group("Menu sky")
@export var sky_color: Color = Color.BLACK
@export var moon_color: Color = Color.WHITE


func problems() -> Array[String]:
	var found: Array[String] = super()
	var tones: Dictionary[String, Array] = {
		"far_stone": [far_stone, 4], "wood": [wood, 3], "steel": [steel, 3],
		"cloth": [cloth, 3], "leather": [leather, 3], "gold": [gold, 3],
	}
	for key: String in tones:
		var colors: PackedColorArray = tones[key][0]
		var needed: int = tones[key][1]
		if colors.size() < needed:
			found.append("%s needs %d colors, has %d" % [key, needed, colors.size()])
	return found

class_name HubLook
extends ZoneLook
## Colors of the cathedral hall. The stone comes from ZoneLook, the furniture from here.

@export_group("Hub surfaces")
@export var wood: PackedColorArray = []
@export var straw: PackedColorArray = []
@export var iron: PackedColorArray = []
@export_group("Shaft")
## The cold light and air that come up from below.
@export var depth_color: Color = Color.WHITE
@export_range(0.0, 20.0) var depth_energy: float = 3.0


func problems() -> Array[String]:
	var found: Array[String] = super()
	var tones: Dictionary[String, PackedColorArray] = {"wood": wood, "straw": straw, "iron": iron}
	for key: String in tones:
		if tones[key].size() < 3:
			found.append("%s needs 3 colors, has %d" % [key, tones[key].size()])
	return found
